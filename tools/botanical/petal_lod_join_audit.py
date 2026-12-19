"""Offline continuity audit for two adjacent fixed-pose petal LOD captures."""
import math
import struct
from fractions import Fraction
from petal_control_export_pairing import _load, _keys, _sha, _id

CONTRACT = "petal-qUV-bernstein-clockwise-meters-uniform-face-v1"
FIELDS = {"pose_id", "lod_pair", "contract", "exporter_revision", "precision",
          "vertex_keys", "start", "finish", "uv", "indices"}

def _read(blob, pose, pair, revision):
    g = _load(blob)
    if (type(g) is not dict or set(g) != FIELDS or g["pose_id"] != pose
        or g["exporter_revision"] != revision or g["contract"] != CONTRACT
        or type(g["lod_pair"]) is not list or len(g["lod_pair"]) != 2
        or any(type(x) is not int for x in g["lod_pair"])
        or tuple(g["lod_pair"]) != pair):
        raise ValueError("capture identity")
    keys = _keys(g["vertex_keys"])
    n = len(keys)
    precision = g["precision"]
    if precision not in ("binary32", "binary64"):
        raise ValueError("precision")
    fmt, width = ("<f", 8) if precision == "binary32" else ("<d", 16)
    def scalar(s):
        if (type(s) is not str or len(s) != width
            or any(c not in "0123456789abcdef" for c in s)):
            raise ValueError("scalar encoding")
        v = struct.unpack(fmt, bytes.fromhex(s))[0]
        if not math.isfinite(v):
            raise ValueError("nonfinite scalar")
        return Fraction(v)
    def rows(field, dim):
        data = g[field]
        if (type(data) is not list or len(data) != n or
            any(type(r) is not list or len(r) != dim for r in data)):
            raise ValueError("array shape")
        return [tuple(map(scalar, r)) for r in data]
    ix = g["indices"]
    if (type(ix) is not list or not 0 < len(ix) <= 30720 or len(ix) % 3
        or any(type(i) is not int or not 0 <= i < n for i in ix)
        or len(set(ix)) != n):
        raise ValueError("index coverage")
    faces = [tuple(ix[k:k+3]) for k in range(0, len(ix), 3)]
    for a,b,c in faces:
        if len({a,b,c}) != 3 or not keys[a][:2] == keys[b][:2] == keys[c][:2]:
            raise ValueError("triangle identity")
    return keys, rows("start",3), rows("finish",3), rows("uv",2), faces, precision

def _split(a,b,c):
    def mid(x,y):
        return tuple((i+j)/2 for i,j in zip(x,y))
    ab,bc,ca = mid(a,b),mid(b,c),mid(c,a)
    return ((a,ab,ca),(ab,b,bc),(ca,bc,c),(ab,bc,ca))

def audit_join(left, right, pose, level, revision, position_tol, uv_tol):
    """Left pair (level-1,level), right (level,level+1).
    Inputs must be independently captured at one fixed pose, chart and frame.
    Tolerances are explicit rational Euclidean distances in meters / UV units.
    This checks geometry and UV continuity, not shading continuity.
    """
    if (type(level) is not int or not 1 <= level <= 4 or
        not _id(pose) or not _id(revision) or
        any(type(t) is not Fraction or t < 0 for t in (position_tol,uv_tol))):
        raise ValueError("join policy")
    lk,_,end,lu,lf,lp = _read(left,pose,(level-1,level),revision)
    rk,start,_,ru,rf,rp = _read(right,pose,(level,level+1),revision)
    if lp != rp or len(rf) != 4*len(lf):
        raise ValueError("precision or subdivision count")
    # Canonical child face order: 0,1,2,3 per parent. Do not infer
    # correspondence by nearest spatial point (would hide seam errors).
    max_p = max_uv = Fraction(0)
    inherited = {}
    for parent,(a,b,c) in enumerate(lf):
        expected_p = _split(end[a],end[b],end[c])
        expected_uv = _split(lu[a],lu[b],lu[c])
        for child in range(4):
            for corner,j in enumerate(rf[4*parent+child]):
                if rk[j][:2] != lk[a][:2]:
                    raise ValueError("chart changed at join")
                dp = sum((x-y)**2 for x,y in zip(start[j],expected_p[child][corner]))
                du = sum((x-y)**2 for x,y in zip(ru[j],expected_uv[child][corner]))
                if dp > position_tol**2 or du > uv_tol**2:
                    raise ValueError(f"join residual parent={parent} child={child} corner={corner}")
                max_p,max_uv = max(max_p,dp),max(max_uv,du)
        for old,child,corner in ((a,0,0),(b,1,1),(c,2,2)):
            new = rf[4*parent+child][corner]
            if lk[old] != rk[new] or inherited.setdefault(old,new) != new:
                raise ValueError("inherited vertex identity changed")
    if len(inherited) != len(lk) or len(set(inherited.values())) != len(lk):
        raise ValueError("inherited vertex coverage")
    return dict(status="join_geometry_uv_only", pose_id=pose, shared_level=level,
                left_sha256=_sha(left),right_sha256=_sha(right),
                inherited_vertices=len(inherited), corner_checks=3*len(rf),
                position_max_squared=str(max_p),uv_max_squared=str(max_uv),
                position_tol=str(position_tol),uv_tol=str(uv_tol))

if __name__ == "__main__":
    import json
    from copy import deepcopy
    def dump(g):
        return json.dumps(g,allow_nan=False).encode()
    def fixture(precision):
        fmt = "<f" if precision == "binary32" else "<d"
        p = [(0,0,0),(0,2,0),(2,0,0),(0,1,0),(1,1,0),(1,0,0)]
        uv = [(x/2,y/2) for x,y,z in p]
        def make(pair,n,indices):
            def pack(rows):
                return [[struct.pack(fmt,v).hex() for v in row] for row in rows[:n]]
            return dict(pose_id="half",lod_pair=pair,contract=CONTRACT,
                exporter_revision="v1",precision=precision,
                vertex_keys=[["p0","upper",str(i)] for i in range(n)],
                start=pack(p),finish=pack(p),uv=pack(uv),indices=indices)
        return make([0,1],3,[0,1,2]),make([1,2],6,[0,3,5,3,1,4,5,4,2,3,4,5])
    for precision in ("binary32","binary64"):
        l,r=fixture(precision)
        def run(a=l,b=r,t=Fraction(0)):
            return audit_join(dump(a),dump(b),"half",1,"v1",t,Fraction(0))
        assert run()["corner_checks"] == 12
        assert run()["inherited_vertices"] == 3
        assert run()["position_max_squared"] == "0"
        fmt = "<f" if precision == "binary32" else "<d"
        shift = deepcopy(r)
        shift["start"][3][2]=struct.pack(fmt,0.125).hex()
        assert run(b=shift,t=Fraction(1,8))["position_max_squared"] == "1/64"
        cases=[shift]
        for field,value in (("pose_id","other"),("lod_pair",[2,3]),
                            ("indices",[0,5,3]+r["indices"][3:])):
            bad=deepcopy(r);bad[field]=value;cases.append(bad)
        bad=deepcopy(r);bad["uv"][3][0]=struct.pack(fmt,0.25).hex();cases.append(bad)
        bad=deepcopy(r);bad["vertex_keys"][0][2]="changed";cases.append(bad)
        bad=deepcopy(r);bad["vertex_keys"][3][1]="under";cases.append(bad)
        for bad in cases:
            try: run(b=bad)
            except ValueError: pass
            else: raise AssertionError("expected rejection")
    print("8 positive assertions and 14 expected rejections")
