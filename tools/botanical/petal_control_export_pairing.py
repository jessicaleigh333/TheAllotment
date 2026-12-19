# Issue #61 comment 7858974611 — offline manifest-bound pairing.
# Run: python tools/botanical/petal_control_export_pairing.py
# Synthetic fixture not yet executed; no gameplay integration.
import hashlib
import json
from math import isfinite

MAX_BYTES = 32 * 1024 * 1024
MAX_VERTICES = 65536

def _load(blob):
    if type(blob) is not bytes or not 0 < len(blob) <= MAX_BYTES:
        raise ValueError("blob size/type")
    def pairs(items):
        out = {}
        for k, v in items:
            if k in out:
                raise ValueError("duplicate JSON key")
            out[k] = v
        return out
    def invalid(_):
        raise ValueError("nonfinite JSON constant")
    return json.loads(blob.decode("utf-8"), object_pairs_hook=pairs,
                      parse_constant=invalid)

def _sha(blob):
    return hashlib.sha256(blob).hexdigest()

def _id(x):
    return (type(x) is str and 0 < len(x) <= 128
            and all(33 <= ord(c) <= 126 for c in x))

def _keys(keys):
    if type(keys) is not list or not 0 < len(keys) <= MAX_VERTICES:
        raise ValueError("vertex count")
    if any(type(k) is not list or len(k) != 3
           or not all(map(_id, k)) for k in keys):
        raise ValueError("organ/chart/vertex key")
    keys = [tuple(k) for k in keys]
    if len(set(keys)) != len(keys):
        raise ValueError("duplicate vertex identity")
    return keys

def pair_control_exports(manifest_blob, reference_blob, engine_blob,
                         reference_revision, engine_revision):
    """Strict offline pairing; caller independently verifies manifest provenance."""
    m = _load(manifest_blob)
    if type(m) is not dict or set(m) != {
        "geometry_sha256", "pose_id", "lod_pair", "contract", "vertex_keys"
    }:
        raise ValueError("manifest fields")
    h = m["geometry_sha256"]
    if (type(h) is not str or len(h) != 64
        or any(c not in "0123456789abcdef" for c in h)):
        raise ValueError("geometry digest")
    if (not _id(m["pose_id"]) or m["contract"] !=
        "petal-qUV-bernstein-clockwise-meters-uniform-face-v1"):
        raise ValueError("pose/contract")
    lod = m["lod_pair"]
    if (type(lod) is not list or len(lod) != 2
        or any(type(v) is not int for v in lod)
        or not 0 <= lod[0] < lod[1] <= 5 or lod[1] != lod[0] + 1):
        raise ValueError("LOD pair")
    keys = _keys(m["vertex_keys"])
    digest = _sha(manifest_blob)
    def read(blob, role, revision):
        e = _load(blob)
        if (not _id(revision) or type(e) is not dict or set(e) != {
            "manifest_sha256", "role", "revision", "vertex_keys", "controls"
        } or e["manifest_sha256"] != digest or e["role"] != role
            or e["revision"] != revision or _keys(e["vertex_keys"]) != keys):
            raise ValueError("export identity/order")
        rows = e["controls"]
        if type(rows) is not list or len(rows) != len(keys):
            raise ValueError("control count")
        # q/U/V controls: explicit rational strings for exact reference,
        # integer/finite binary64 numbers for cached engine coefficients.
        from fractions import Fraction
        import re
        def scalar(x):
            if role == "reference":
                if (type(x) is not str or len(x) > 512 or
                    not re.fullmatch(r"-?[0-9]+/[1-9][0-9]*", x)):
                    raise ValueError("reference rational")
                return Fraction(x)
            if type(x) is int and x.bit_length() <= 1024:
                return x
            if type(x) is float and isfinite(x):
                return x
            raise ValueError("engine scalar")
        out = []
        for row in rows:
            if (type(row) is not list or len(row) != 4
                or type(row[3]) is not int or row[3] not in (-1, 1)):
                raise ValueError("row/sign")
            groups = []
            for group, n in zip(row[:3], (3, 2, 2)):
                if (type(group) is not list or len(group) != n
                    or any(type(v) is not list or len(v) != 3 for v in group)):
                    raise ValueError("control shape")
                groups.append([tuple(map(scalar, v)) for v in group])
            out.append((*groups, row[3]))
        return out
    ref = read(reference_blob, "reference", reference_revision)
    eng = read(engine_blob, "engine", engine_revision)
    return dict(reference=ref, engine=eng, vertex_keys=keys,
                manifest_sha256=digest, reference_sha256=_sha(reference_blob),
                engine_sha256=_sha(engine_blob))

if __name__ == "__main__":
    from copy import deepcopy
    from fractions import Fraction
    def blob(x):
        return json.dumps(x, separators=(",", ":"), allow_nan=False).encode()
    keys = [["p0","upper","v0"], ["p0","under","v0"]]
    m = dict(geometry_sha256="a"*64, pose_id="open-half", lod_pair=[0,1],
        contract="petal-qUV-bernstein-clockwise-meters-uniform-face-v1",
        vertex_keys=keys)
    mb = blob(m)
    def envelope(role, rev, z):
        row = [[[z]*3 for _ in range(n)] for n in (3,2,2)] + [1]
        return dict(manifest_sha256=_sha(mb), role=role, revision=rev,
                    vertex_keys=keys, controls=[deepcopy(row),deepcopy(row)])
    r = envelope("reference","oracle-v1","1/3")
    e = envelope("engine","cache-v1",0.3333333333333333)
    def run(r0=r,e0=e,m0=mb):
        return pair_control_exports(m0,blob(r0),blob(e0),"oracle-v1","cache-v1")
    assert run()["reference"][0][0][0][0] == Fraction(1,3)
    assert run()["engine"][0][0][0][0] == e["controls"][0][0][0][0]
    assert run()["vertex_keys"] == [tuple(k) for k in keys]
    cases = []
    for field, value in [
        ("vertex_keys",list(reversed(keys))),
        ("vertex_keys",[keys[0],keys[0]]),
        ("manifest_sha256","b"*64),
        ("revision","stale"),
        ("role","reference"),
        ("controls",e["controls"][:1]),
    ]:
        bad = deepcopy(e); bad[field] = value; cases.append((r,bad,mb))
    bad = deepcopy(e); bad["controls"][0][3] = True; cases.append((r,bad,mb))
    bad = deepcopy(r); bad["controls"][0][0][0][0] = "1/0"; cases.append((bad,e,mb))
    bad = deepcopy(r); bad["controls"][0][0][0][0] = 0.333; cases.append((bad,e,mb))
    stale = dict(m,pose_id="closed"); cases.append((r,e,blob(stale)))
    cases.append((r,e,mb.replace(b'"pose_id":',b'"pose_id":"other","pose_id":')))
    for rr,ee,mm in cases:
        try: run(rr,ee,mm)
        except ValueError: pass
        else: raise AssertionError("expected identity/format rejection")
    print("3 assertions; 11 expected rejections")
