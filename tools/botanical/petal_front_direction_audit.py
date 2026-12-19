"""Offline petal geometric front-direction gate for a declared Godot basis."""
from fractions import Fraction
from math import isfinite

def _q(x):
    if type(x) not in (int, float, Fraction) or (type(x) is float and not isfinite(x)):
        raise ValueError("expected finite native number or exact Fraction")
    return Fraction(x)

def _vec(v):
    if not isinstance(v, (list, tuple)) or len(v) != 3:
        raise ValueError("expected three coordinates")
    return tuple(map(_q, v))

def _sub(a, b):
    return tuple(x-y for x,y in zip(a,b))

def _cross(a, b):
    x,y,z = a
    u,v,w = b
    return (y*w-z*v, z*u-x*w, x*v-y*u)

def _dot(a, b):
    return sum(x*y for x,y in zip(a,b))

def _cycle(k):
    return min(k, k[1:]+k[:1], k[2:]+k[:2])

def audit_front_directions(positions, faces, keys, basis_columns, references,
                           expected_det_sign=1):
    """references: {canonical oriented key triple: nonzero target-space direction}.
    May cover selected witness faces; not a full-mesh orientation proof.
    Basis columns map source vectors into target right-handed coordinates.
    References must be independently approved for this exact snapshot.
    """
    if type(expected_det_sign) is not int or expected_det_sign not in (-1,1):
        raise ValueError("invalid expected determinant sign")
    if not isinstance(basis_columns, (list,tuple)) or len(basis_columns) != 3:
        raise ValueError("expected three basis columns")
    a,b,c = map(_vec, basis_columns)
    det = _dot(a, _cross(b,c))
    if not det or (det > 0) != (expected_det_sign > 0):
        raise ValueError("singular or unexpected basis handedness")
    if not all(isinstance(s,(list,tuple)) for s in (positions,faces,keys)):
        raise ValueError("expected finite sequences")
    if not keys or len(keys) != len(positions) or any(type(k) is not str or not k for k in keys):
        raise ValueError("invalid vertex keys")
    if len(set(keys)) != len(keys) or not faces:
        raise ValueError("duplicate keys or empty faces")
    if not isinstance(references,dict) or not references:
        raise ValueError("missing independent orientation witnesses")
    refs = {}
    for k,v in references.items():
        if (type(k) is not tuple or len(k) != 3 or
            any(type(x) is not str or not x for x in k) or
            len(set(k)) != 3 or k != _cycle(k)):
            raise ValueError("invalid oriented witness key")
        refs[k] = _vec(v)
        if not any(refs[k]):
            raise ValueError("zero reference direction")
    def transform(v):
        x,y,z = v
        return tuple(x*u+y*w+z*t for u,w,t in zip(a,b,c))
    pts = list(map(_vec,positions))
    seen, used, scores = set(), set(), {}
    for f in faces:
        if (not isinstance(f,(list,tuple)) or len(f) != 3 or
            any(type(i) is not int or not 0 <= i < len(keys) for i in f) or
            len(set(f)) != 3):
            raise ValueError("invalid face indices")
        i,j,k = f
        raw = (keys[i],keys[j],keys[k])
        unordered = tuple(sorted(raw))
        if unordered in seen:
            raise ValueError("duplicate unoriented triangle")
        seen.add(unordered)
        used.update(f)
        key = _cycle(raw)
        if key not in refs:
            continue
        # Godot clockwise front: negative of conventional right-hand cross.
        # Translation cancels from edge differences.
        front = _cross(transform(_sub(pts[k],pts[i])),
                       transform(_sub(pts[j],pts[i])))
        scores[key] = _dot(front,refs[key])
    if used != set(range(len(keys))) or set(scores) != set(refs):
        raise ValueError("missing witness or vertex coverage")
    bad = sorted(k for k,s in scores.items() if s <= 0)
    return {"status":"declared_basis_witness_direction_only",
            "match":not bad, "determinant":str(det),
            "witness_count":len(scores), "nonpositive":bad,
            "signed_dots":[(k,str(scores[k])) for k in sorted(scores)]}

if __name__ == "__main__":
    p = [(0,0,0),(0,1,0),(1,0,0)]
    f = [(0,1,2)]
    k = list("abc")
    I = [(1,0,0),(0,1,0),(0,0,1)]
    R = [(-1,0,0),(0,1,0),(0,0,1)]
    ref = {("a","b","c"):(0,0,1)}
    def check(p=p,f=f,k=k,B=I,r=ref,s=1):
        return audit_front_directions(p,f,k,B,r,s)
    assert check()["match"]
    assert check(f=[(1,2,0)]) == check()
    assert check(p=p[::-1],k=k[::-1],f=[(2,1,0)]) == check()
    assert check(B=[(2,0,0),(1,3,0),(0,0,4)])["signed_dots"][0][1] == "6"
    assert not check(B=R,s=-1)["match"]
    assert check(B=R,s=-1,r={("a","b","c"):(0,0,-1)})["match"]
    assert not check(p=[p[0],p[2],p[1]])["match"]
    assert not check(p=[p[0],p[1],(0,2,0)])["match"]
    assert not check(r={("a","b","c"):(1,0,0)})["match"]
    def reject(**kw):
        try:
            check(**kw)
        except ValueError:
            return
        raise AssertionError("invalid orientation evidence accepted")
    reject(B=R)
    reject(B=[(1,0,0),(0,1,0),(0,0,0)])
    reject(B=[(1,0,0),(0,float("nan"),0),(0,0,1)])
    reject(f=[(0,2,1)])
    reject(f=[(0,1,True)])
    reject(r={("a","b","c"):(0,0,0)})
    reject(k=["a","a","c"])
    reject(r={})
    reject(f=[(0,1,2),(0,2,1)])
    print("9 comparison assertions; 9 expected input rejections")
