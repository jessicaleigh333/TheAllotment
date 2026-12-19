"""Offline full-face petal front margin audit, exact rational arithmetic."""
from fractions import Fraction
from math import isfinite

def q(x):
    if type(x) not in (int, float, Fraction) or (type(x) is float and not isfinite(x)):
        raise ValueError("nonfinite or unsupported scalar")
    return Fraction(x)

def vec(v):
    if not isinstance(v, (list, tuple)) or len(v) != 3:
        raise ValueError("expected vector of length three")
    return tuple(map(q, v))

def dot(a, b):
    return sum(x*y for x,y in zip(a,b))

def cross(a,b):
    x,y,z = a
    u,v,w = b
    return (y*w-z*v, z*u-x*w, x*v-y*u)

def sub(a,b):
    return tuple(x-y for x,y in zip(a,b))

def cycle(k):
    return min(k, k[1:]+k[:1], k[2:]+k[:2])

def audit_front_margins(positions, faces, keys, basis_columns, references,
                        *, min_area_m2, min_cos_squared, max_frobenius_condition,
                        expected_det_sign=1):
    """All faces require independently approved target-space direction references.
    Target units meters. No threshold defaults: caller must approve them.
    min_cos_squared in (0,1]; positive signed dot also required.
    """
    area, cosine, condition = map(q, (min_area_m2, min_cos_squared,
                                     max_frobenius_condition))
    if area <= 0 or not 0 < cosine <= 1 or condition < 3:
        raise ValueError("invalid independent margin policy")
    if type(expected_det_sign) is not int or expected_det_sign not in (-1,1):
        raise ValueError("invalid expected determinant sign")
    if not isinstance(basis_columns,(tuple,list)) or len(basis_columns) != 3:
        raise ValueError("expected three basis columns")
    a,b,c = map(vec,basis_columns)
    cof = (cross(b,c),cross(c,a),cross(a,b))
    det = dot(a,cof[0])
    if not det or (det > 0) != (expected_det_sign > 0):
        raise ValueError("singular or unexpected basis handedness")
    # Inverse rows are cofactor vectors divided by determinant.
    cond2 = sum(dot(v,v) for v in (a,b,c))*sum(dot(v,v) for v in cof)/det**2
    def transform(v):
        return tuple(dot(v,row) for row in zip(a,b,c))
    if not all(isinstance(s,(list,tuple)) for s in (positions,faces,keys)):
        raise ValueError("expected bounded input sequences")
    if not keys or len(keys) != len(positions) or not faces or any(
        type(k) is not str or not k for k in keys
    ) or len(set(keys)) != len(keys):
        raise ValueError("invalid stable keys or geometry")
    if not isinstance(references,dict) or not references:
        raise ValueError("missing independent full-face manifest")
    refs = {}
    for k,v in references.items():
        if (type(k) is not tuple or len(k) != 3 or
            any(type(x) is not str or not x for x in k) or
            len(set(k)) != 3 or k != cycle(k)):
            raise ValueError("invalid oriented reference key")
        refs[k] = vec(v)
        if not any(refs[k]):
            raise ValueError("zero reference direction")
    p = list(map(vec,positions))
    seen, used, results = set(), set(), {}
    for f in faces:
        if (not isinstance(f,(tuple,list)) or len(f) != 3 or
            any(type(i) is not int or not 0 <= i < len(keys) for i in f)
            or len(set(f)) != 3):
            raise ValueError("invalid face")
        i,j,k = f
        raw = (keys[i],keys[j],keys[k])
        unordered = tuple(sorted(raw))
        if unordered in seen:
            raise ValueError("duplicate unoriented triangle")
        seen.add(unordered)
        used.update(f)
        key = cycle(raw)
        if key not in refs:
            raise ValueError("unwitnessed oriented face")
        front = cross(transform(sub(p[k],p[i])),transform(sub(p[j],p[i])))
        n2, r2, s = dot(front,front), dot(refs[key],refs[key]), dot(front,refs[key])
        # Triangle area is half the cross magnitude, without square roots.
        reasons = []
        if n2 < 4*area**2:
            reasons.append("area_below_floor")
        if s <= 0:
            reasons.append("nonpositive_front")
        elif s*s < cosine*n2*r2:
            reasons.append("alignment_below_floor")
        results[key] = {"area_squared_m4":str(n2/4),
                        "cos_squared":str(s*s/(n2*r2)) if n2 else None,
                        "signed_dot":str(s),"failures":reasons}
    if used != set(range(len(keys))) or set(results) != set(refs):
        raise ValueError("missing face reference or vertex coverage")
    basis_ok = cond2 <= condition**2
    return {"status":"declared_basis_full_face_margins_only",
            "match":basis_ok and all(not r["failures"] for r in results.values()),
            "basis_ok":basis_ok,"frobenius_condition_squared":str(cond2),
            "faces":[(k,results[k]) for k in sorted(results)]}

if __name__ == "__main__":
    F = Fraction
    p = [(0,0,0),(0,1,0),(1,0,0)]
    f = [(0,1,2)]
    k = list("abc")
    I = [(1,0,0),(0,1,0),(0,0,1)]
    r = {("a","b","c"):(0,0,1)}
    def check(p=p,f=f,k=k,B=I,r=r,a=F(1,2),c=F(4,5),m=3,s=1):
        return audit_front_margins(p,f,k,B,r,min_area_m2=a,
            min_cos_squared=c,max_frobenius_condition=m,expected_det_sign=s)
    assert check()["match"]
    assert check()["frobenius_condition_squared"] == "9"
    assert check(f=[(1,2,0)]) == check()
    assert check(p=p[::-1],k=k[::-1],f=[(2,1,0)]) == check()
    assert not check(p=[p[0],p[1],(F(1,100),0,0)])["match"]
    assert not check(p=[p[0],p[1],p[2]],r={("a","b","c"):(1,0,1)})["match"]
    assert check(r={("a","b","c"):(1,0,2)})["match"]  # exact cosine boundary
    assert check(r={("a","b","c"):(3,0,6)})["match"]
    assert not check(r={("a","b","c"):(0,0,-1)})["match"]
    assert not check(p=[p[0],p[1],(0,2,0)])["match"]
    assert check(B=[(2,0,0),(0,2,0),(0,0,2)])["match"]
    ill = [(1,0,0),(0,1,0),(0,0,F(1,1000))]
    assert not check(B=ill,m=100)["basis_ok"]  # geometry unchanged, basis ill-conditioned
    assert check(B=ill,m=2000)["match"]
    assert not check(B=[(-1,0,0),(0,1,0),(0,0,1)],s=-1)["match"]
    def reject(**kw):
        try:
            check(**kw)
        except ValueError:
            return
        raise AssertionError("invalid evidence accepted")
    reject(a=0)
    reject(c=0)
    reject(c=F(11,10))
    reject(m=2)
    reject(a=True)
    reject(B=[(1,0,0),(0,1,0),(0,0,0)])
    reject(B=[(-1,0,0),(0,1,0),(0,0,1)])
    reject(r={("a","b","c"):(0,0,0)})
    reject(r={("a","c","b"):(0,0,1)})
    reject(p=p+[(1,1,0)],k=k+["d"],f=f+[(1,3,2)])
    reject(f=f+[(2,1,0)])
    reject(p=[p[0],p[1],(float("inf"),0,0)])
    print("14 comparison assertions; 12 expected input rejections")
