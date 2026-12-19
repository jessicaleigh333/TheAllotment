# Issue #61 comment 7857972189 — offline cached control residual bounds.
# Run: python tools/botanical/petal_control_residual.py
# Engine export mapping: normals a,b,c -> q; u0,u1 -> U; v0,v1 -> V.
# Sign must be independently exported/verified, not copied from reference.
# Pair by verified vertex/chart IDs, fixed pose, topology and units before use.
# No live gameplay integration or production tolerances; see issue comment.
from fractions import Fraction as F
from math import isfinite


def control_residual(reference, engine, limits):
    """Compare q/U/V Bernstein controls in identical vertex/chart order.

    Per-field squared norm bounds, not normalized frame or shader errors.
    """
    def scalar(x):
        if type(x) not in (int, float, F) or (type(x) is float and not isfinite(x)):
            raise ValueError('nonfinite or unsupported scalar')
        return F(x)
    def record(r):
        if len(r) != 4 or type(r[3]) is not int or r[3] not in (-1, 1):
            raise ValueError('record/sign')
        out = []
        for controls, count in zip(r[:3], (3, 2, 2)):
            if len(controls) != count or any(len(v) != 3 for v in controls):
                raise ValueError('control shape')
            out.append([tuple(map(scalar, v)) for v in controls])
        return out, r[3]
    def sq(v): return sum(x*x for x in v)
    def mid(a,b): return tuple((x+y)/2 for x,y in zip(a,b))
    if not 0 < len(reference) == len(engine) <= 65536 or len(limits) != 3:
        raise ValueError('sizes')
    limits = tuple(map(scalar, limits))
    if any(x < 0 for x in limits): raise ValueError('negative tolerance')
    maxima = [None]*3
    wrong_sign = []
    for i, (r,e) in enumerate(zip(reference,engine)):
        r,rs = record(r); e,es = record(e)
        if rs != es: wrong_sign.append(i)
        for j,(a,b) in enumerate(zip(r,e)):
            d = [tuple(y-x for x,y in zip(v,w)) for v,w in zip(a,b)]
            hi = max(map(sq,d))
            m = mid(d[0],d[1]) if len(d)==2 else mid(mid(d[0],d[1]),mid(d[1],d[2]))
            lo = max(sq(d[0]),sq(m),sq(d[-1]))
            if maxima[j] is None:
                maxima[j] = [lo,i,hi,i]
            else:
                if lo > maxima[j][0]: maxima[j][0:2] = [lo,i]
                if hi > maxima[j][2]: maxima[j][2:4] = [hi,i]
    fields = {}
    for name, limit, (lo,li,hi,ui) in zip(('q','U','V'),limits,maxima):
        status = 'bounded' if hi <= limit*limit else ('exceeds_at_sample' if lo > limit*limit else 'unresolved')
        fields[name] = dict(lower_sq=lo, lower_vertex=li, upper_sq=hi, upper_vertex=ui, status=status)
    return dict(fields=fields, sign_mismatches=wrong_sign,
                accepted=not wrong_sign and all(f['status']=='bounded' for f in fields.values()))


if __name__ == '__main__':
    z=(0,0,0); x=(1,0,0); y=(0,1,0)
    r=((z,z,z),(z,z),(z,z),1)
    e=((z,x,z),(z,y),(z,z),1)
    out=control_residual([r],[e],(1,1,0))
    assert out['accepted'] and out['fields']['q']['lower_sq']==F(1,4)
    assert out['fields']['q']['upper_sq']==1
    assert control_residual([r],[e],(F(3,4),1,0))['fields']['q']['status']=='unresolved'
    assert control_residual([r],[e],(F(1,4),1,0))['fields']['q']['status']=='exceeds_at_sample'
    assert not control_residual([r],[(*r[:3],-1)],(0,0,0))['accepted']
    assert control_residual([r],[r],(0,0,0))['accepted']
    assert control_residual([r,r],[r,e],(1,1,0))['fields']['q']['upper_vertex']==1
    import random
    rng=random.Random(61); checks=0
    for _ in range(100):
        d=tuple(tuple(rng.randrange(-5,6) for k in range(3)) for j in range(3))
        f=control_residual([r],[(d,r[1],r[2],1)],(20,0,0))['fields']['q']
        for j in range(65):
            t=F(j,64); v=tuple((1-t)**2*a+2*t*(1-t)*b+t*t*c for a,b,c in zip(*d))
            assert sum(k*k for k in v)<=f['upper_sq']; checks+=1
    rejected=0
    for bad in ([], [(*r[:3],True)], [(((float('nan'),0,0),z,z),r[1],r[2],1)], [((z,z),r[1],r[2],1)]):
        try: control_residual([r],bad,(1,1,1))
        except ValueError: rejected+=1
        else: raise AssertionError('expected rejection')
    print(checks,'sample bounds; 7 assertions; ',rejected,'rejections')
