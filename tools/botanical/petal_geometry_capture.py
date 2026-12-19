# Issue #61 comment 7859756457 — synthetic fixture, not yet executed.
"""Offline bit-exact geometry -> manifest/reference export adapter.
Run from repository root: python tools/botanical/petal_geometry_capture.py
Requires sibling pairing and exact mesh control candidates from #61.
"""
import json
import struct
from fractions import Fraction
from math import isfinite
from petal_control_export_pairing import _load, _sha, _id, _keys, MAX_BYTES, pair_control_exports
from petal_exact_mesh_controls import exact_mesh_controls

CONTRACT = "petal-qUV-bernstein-clockwise-meters-uniform-face-v1"

def _dump(obj):
    blob = json.dumps(obj, separators=(",", ":"), allow_nan=False).encode("utf-8")
    if len(blob) > MAX_BYTES:
        raise ValueError("output blob too large")
    return blob

def build_reference(geometry_blob, expected_pose, expected_lod, expected_exporter,
                    reference_revision, min_uv_det):
    """Trust caller's independently captured bytes and expected revision.
    Each scalar is a little-endian IEEE754 bit string (8/16 lowercase hex chars).
    Precision describes actual source storage, not a desired future conversion.
    """
    g = _load(geometry_blob)
    if type(g) is not dict or set(g) != {
        "pose_id", "lod_pair", "contract", "exporter_revision", "precision",
        "vertex_keys", "start", "finish", "uv", "indices"
    }:
        raise ValueError("geometry fields")
    lod = g["lod_pair"]
    if (not all(map(_id, (expected_pose, expected_exporter, reference_revision)))
        or g["pose_id"] != expected_pose or g["exporter_revision"] != expected_exporter
        or g["contract"] != CONTRACT or type(lod) is not list or len(lod) != 2
        or any(type(v) is not int for v in lod)
        or not 0 <= lod[0] < lod[1] <= 5 or lod[1] != lod[0]+1
        or tuple(lod) != tuple(expected_lod)):
        raise ValueError("geometry identity")
    if type(min_uv_det) is not Fraction or min_uv_det <= 0:
        raise ValueError("explicit positive rational UV policy required")
    precision = g["precision"]
    if precision not in ("binary32", "binary64"):
        raise ValueError("precision")
    fmt, width = ("<f", 8) if precision == "binary32" else ("<d", 16)
    keys = _keys(g["vertex_keys"])
    n = len(keys)
    def scalar(x):
        if (type(x) is not str or len(x) != width
            or any(c not in "0123456789abcdef" for c in x)):
            raise ValueError("scalar bit string")
        v = struct.unpack(fmt, bytes.fromhex(x))[0]
        if not isfinite(v):
            raise ValueError("nonfinite geometry")
        return Fraction(v)
    def rows(field, dim):
        data = g[field]
        if (type(data) is not list or len(data) != n
            or any(type(row) is not list or len(row) != dim for row in data)):
            raise ValueError("geometry array shape")
        return [tuple(map(scalar,row)) for row in data]
    ix = g["indices"]
    if (type(ix) is not list or not 0 < len(ix) <= 30720 or len(ix)%3
        or any(type(i) is not int or not 0 <= i < n for i in ix)):
        raise ValueError("indices")
    for k in range(0,len(ix),3):
        a,b,c = ix[k:k+3]
        if not keys[a][:2] == keys[b][:2] == keys[c][:2]:
            raise ValueError("triangle crosses organ/chart identity")
    controls = exact_mesh_controls(rows("start",3), rows("finish",3),
                                   rows("uv",2), ix, min_uv_det)
    def rational(v):
        s = f"{v.numerator}/{v.denominator}"
        if len(s)>512:
            raise ValueError("reference rational exceeds pairing contract")
        return s
    encoded = [[[list(map(rational, v)) for v in group]
                for group in row[:3]] + [row[3]] for row in controls]
    manifest = _dump(dict(geometry_sha256=_sha(geometry_blob), pose_id=expected_pose,
                          lod_pair=lod, contract=CONTRACT, vertex_keys=g["vertex_keys"]))
    reference = _dump(dict(manifest_sha256=_sha(manifest), role="reference",
                           revision=reference_revision, vertex_keys=g["vertex_keys"],
                           controls=encoded))
    receipt = dict(geometry_sha256=_sha(geometry_blob), manifest_sha256=_sha(manifest),
                   reference_sha256=_sha(reference), precision=precision,
                   exporter_revision=expected_exporter, reference_revision=reference_revision,
                   min_uv_det=rational(min_uv_det))
    return manifest, reference, receipt

if __name__ == "__main__":
    from copy import deepcopy
    def fixture(precision):
        fmt = "<f" if precision == "binary32" else "<d"
        def pack(rows):
            return [[struct.pack(fmt,v).hex() for v in row] for row in rows]
        p = [(0,0,0),(0,1,0),(1,0,0)]
        return dict(pose_id="half", lod_pair=[0,1], contract=CONTRACT,
                    exporter_revision="export-v1", precision=precision,
                    vertex_keys=[["p0","upper",str(i)] for i in range(3)],
                    start=pack(p), finish=pack([(0,0,0),(0,2,0),(1,0,0)]),
                    uv=pack([(0,0),(0,1),(1,0)]), indices=[0,1,2])
    def run(g):
        return build_reference(_dump(g),"half",(0,1),"export-v1","oracle-v1",Fraction(1,100))
    for precision in ("binary32","binary64"):
        g = fixture(precision)
        m,r,receipt = run(g)
        assert receipt["geometry_sha256"] == _sha(_dump(g))
        env = _load(r)
        assert env["controls"][0][0] == [["0/1","0/1","1/1"],
                                        ["0/1","0/1","3/2"],
                                        ["0/1","0/1","2/1"]]
        engine = dict(env, role="engine", revision="engine-v1",
                      controls=[[[[float(Fraction(v)) for v in p] for p in grp]
                                 for grp in row[:3]]+[row[3]] for row in env["controls"]])
        paired = pair_control_exports(m,r,_dump(engine),"oracle-v1","engine-v1")
        assert paired["reference"] == paired["engine"]
        assert run(g) == (m,r,receipt)
        changed = deepcopy(g)
        changed["finish"][1][1] = changed["start"][1][1]
        assert run(changed)[2]["geometry_sha256"] != receipt["geometry_sha256"]
        assert run(changed)[2]["reference_sha256"] != receipt["reference_sha256"]
    g = fixture("binary32")
    cases = []
    for key,value in [("pose_id","closed"),("lod_pair",[0,2]),("exporter_revision","stale"),
                      ("precision","binary16"),("indices",[0,1,True])]:
        bad = deepcopy(g); bad[key]=value; cases.append(bad)
    bad=deepcopy(g); bad["vertex_keys"][1][1]="under"; cases.append(bad)
    bad=deepcopy(g); bad["start"][0][0]="0000807f"; cases.append(bad)
    bad=deepcopy(g); bad["uv"][0][0]="0000"; cases.append(bad)
    for bad in cases:
        try: run(bad)
        except ValueError: pass
        else: raise AssertionError("expected rejection")
    print("12 assertions across two precisions; 8 expected rejections")
