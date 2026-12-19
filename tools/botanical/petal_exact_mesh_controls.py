# Issue #61 comment 7856846147 — offline geometry reference only.
# Run: python tools/botanical/petal_exact_mesh_controls.py
# Feed vertex records to petal_tangent_conditioning_reference.certify_frame.
from fractions import Fraction as F
from math import isfinite

def exact_mesh_controls(start, finish, uv, ix, min_uv_det):
    """Offline oracle: clockwise faces, fixed UV, split charts, uniform face sums."""
    def scalar(x):
        if type(x) not in (int, float, F) or (type(x) is float and not isfinite(x)):
            raise ValueError('scalar')
        return F(x)
    def rows(data, width):
        if any(len(row) != width for row in data): raise ValueError('shape')
        return [tuple(map(scalar,row)) for row in data]
    def add(a,b): return tuple(x+y for x,y in zip(a,b))
    def sub(a,b): return tuple(x-y for x,y in zip(a,b))
    def mul(a,s): return tuple(x*s for x in a)
    def cross(a,b): return (a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0])
    n=len(start); eps=scalar(min_uv_det)
    if not 3<=n<=65536 or len(finish)!=n or len(uv)!=n or not 0<len(ix)<=30720 or len(ix)%3 or eps<=0:
        raise ValueError('sizes/policy')
    p0,p1,uv=rows(start,3),rows(finish,3),rows(uv,2)
    sums=[[(F(0),)*3 for _ in range(7)] for _ in range(n)]
    signs=[0]*n
    for k in range(0,len(ix),3):
        a,b,c=ix[k:k+3]
        if any(type(i) is not int or not 0<=i<n for i in (a,b,c)) or len({a,b,c})!=3:
            raise ValueError('index')
        d,e=sub(uv[b],uv[a]),sub(uv[c],uv[a]); det=d[0]*e[1]-d[1]*e[0]
        if abs(det)<=eps: raise ValueError('uv determinant')
        sign=-1 if det>0 else 1  # reversed cross for clockwise front faces
        x,y=sub(p0[b],p0[a]),sub(p0[c],p0[a])
        g,h=sub(p1[b],p1[a]),sub(p1[c],p1[a])
        def deriv(x,y):
            return (mul(sub(mul(x,e[1]),mul(y,d[1])),1/det),
                    mul(sub(mul(y,d[0]),mul(x,e[0])),1/det))
        u0,v0=deriv(x,y); u1,v1=deriv(g,h)
        controls=(cross(y,x),mul(add(cross(y,g),cross(h,x)),F(1,2)),cross(h,g),u0,u1,v0,v1)
        for i in (a,b,c):
            if signs[i] not in (0,sign): raise ValueError('mixed chart')
            signs[i]=sign
            sums[i]=[add(old,new) for old,new in zip(sums[i],controls)]
    if 0 in signs: raise ValueError('unused index')
    return [(tuple(s[:3]),tuple(s[3:5]),tuple(s[5:7]),sign) for s,sign in zip(sums,signs)]

if __name__=='__main__':
    a=[(0,0,0),(0,1,0),(1,0,0),(1,1,0)]
    b=[(0,0,0),(0,2,1),(2,0,0),(1,1,2)]
    uv=[(0,0),(0,1),(1,0),(1,1)]; ix=[0,1,2,2,1,3]; eps=F(1,100)
    def blend(x,y,t): return tuple((1-t)*i+t*j for i,j in zip(x,y))
    def at(c,t):
        while len(c)>1: c=[blend(x,y,t) for x,y in zip(c,c[1:])]
        return c[0]
    checks=0
    for chart in (uv,[(-u,v) for u,v in uv]):
        cached=exact_mesh_controls(a,b,chart,ix,eps)
        for j in range(33):
            t=F(j,32); p=[blend(x,y,t) for x,y in zip(a,b)]
            direct=exact_mesh_controls(p,p,chart,ix,eps)
            for (q,u,v,s),(Q,U,V,S) in zip(cached,direct):
                assert (at(q,t),at(u,t),at(v,t),s)==(Q[0],U[0],V[0],S)
                checks+=1
    assert exact_mesh_controls(a,a,uv,ix,eps)[0]==(((0,0,1),)*3,((1,0,0),)*2,((0,1,0),)*2,1)
    assert exact_mesh_controls(a,a,[(-u,v) for u,v in uv],ix,eps)[0][-1]==-1
    rejected=0
    for chart,indices in (([(0,0)]*4,ix),(uv,[0,1,2]),(uv,[0,1,4]),(uv,[0,1,2,0,2,1]),(uv,[0,0,2])):
        try: exact_mesh_controls(a,b,chart,indices,eps)
        except ValueError: rejected+=1
        else: raise AssertionError('expected rejection')
    print(checks,'exact per-vertex frame comparisons; 2 analytic checks;',rejected,'rejections')
