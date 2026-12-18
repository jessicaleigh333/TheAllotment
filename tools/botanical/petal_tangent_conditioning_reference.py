# Issue #61 comment 7855799931 — offline serialized-control reference only.
# Run: python tools/botanical/petal_tangent_conditioning_reference.py
# No Godot runtime integration; see issue comment for validation limits.
from fractions import Fraction as F
from math import isfinite


def certify_frame(q, u, v, sign, minima, max_depth=8):
    """Exact-rational offline oracle for the serialized Bernstein controls.
    minima = (normal magnitude, projected U magnitude, V magnitude, cosine).
    Input scalars: int, finite float (exact binary value), or Fraction.
    """
    def scalar(x):
        if type(x) not in (int, float, F) or (type(x) is float and not isfinite(x)):
            raise ValueError('invalid scalar')
        return F(x)
    def controls(x, n):
        if len(x) != n or any(len(p) != 3 for p in x):
            raise ValueError('control shape')
        return tuple(tuple(map(scalar, p)) for p in x)
    def dot(a,b): return sum(x*y for x,y in zip(a,b))
    def cross(a,b):
        return (a[1]*b[2]-a[2]*b[1], a[2]*b[0]-a[0]*b[2], a[0]*b[1]-a[1]*b[0])
    def mid(a,b): return tuple((x+y)/2 for x,y in zip(a,b))
    def split(c):
        left, right = [c[0]], [c[-1]]
        while len(c)>1:
            c = tuple(mid(a,b) for a,b in zip(c,c[1:]))
            left.append(c[0]); right.append(c[-1])
        return tuple(left), tuple(reversed(right))
    try:
        if type(sign) is not int or sign not in (-1,1) or type(max_depth) is not int or not 0<=max_depth<=10:
            raise ValueError('policy')
        q,u,v = controls(q,3),controls(u,2),controls(v,2)
        n,p,b,c = map(scalar,minima)
        if min(n,p,b,c)<=0 or c>=1: raise ValueError('minima')
    except (TypeError,ValueError,OverflowError):
        return {'status':'invalid'}
    pending = [(q,u,v,F(0),F(1),0)]
    leaves = visited = 0
    while pending:
        q,u,v,lo,hi,depth = pending.pop(); visited += 1
        x,y,z = cross(u[0],v[0]),mid(cross(u[0],v[1]),cross(u[1],v[0])),cross(u[1],v[1])
        coeff = (dot(q[0],x), (dot(q[0],y)+dot(q[1],x))/2,
                 (dot(q[0],z)+4*dot(q[1],y)+dot(q[2],x))/6,
                 (dot(q[1],z)+dot(q[2],y))/2, dot(q[2],z))
        L = min(sign*w for w in coeff)
        Q,A,B = (max(dot(w,w) for w in arr) for arr in (q,u,v))
        if L>0 and Q>0 and A>0 and B>0 and all(L*L>=target for target in (n*n*A*B,p*p*Q*B,b*b*Q*A,c*c*Q*A*B)):
            leaves += 1; continue
        if depth==max_depth:
            return {'status':'unresolved','interval':(str(lo),str(hi)),'visited':visited}
        ql,qr=split(q); ul,ur=split(u); vl,vr=split(v); m=(lo+hi)/2
        pending.extend([(qr,ur,vr,m,hi,depth+1),(ql,ul,vl,lo,m,depth+1)])
    return {'status':'certified_serialized_controls','leaves':leaves,'visited':visited}


if __name__ == '__main__':
    q=[(0,0,1)]*3; u=[(1,0,0),(10,0,0)]; v=[(0,1,0),(0,10,0)]
    m=(F(1,2),F(1,2),F(1,2),F(4,5))
    assert certify_frame(q,u,v,1,m,0)['status']=='unresolved'
    r=certify_frame(q,u,v,1,m,8); assert r['status']=='certified_serialized_controls'; print(r)
    assert certify_frame(q,u,[tuple(-x for x in w) for w in v],-1,m)['status']=='certified_serialized_controls'
    assert certify_frame(q,[(1,0,0),(-1,0,0)],[(0,1,0),(0,-1,0)],1,m)['status']=='unresolved'
    assert certify_frame(q,u,[(0,0,0)]*2,1,m)['status']=='unresolved'
    assert certify_frame(q,u,v,-1,m)['status']=='unresolved'
    assert certify_frame(q,u,v,1,(0,1,1,1))['status']=='invalid'
    assert certify_frame(q,u,[(0,float('nan'),0)]*2,1,m)['status']=='invalid'
    print('8 assertions passed')
