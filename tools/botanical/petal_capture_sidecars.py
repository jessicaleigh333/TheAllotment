# Issue #61 comment 7861232245 — candidate fixture, unexecuted at save.
"""Offline reconciliation of frozen petal geometry JSON with raw sidecars.
Run: python tools/botanical/petal_capture_sidecars.py
Does not establish native memory/GPU provenance or replace build_reference.
"""
import hashlib
import json
import math
import struct

FIELDS = {"start": 3, "finish": 3, "uv": 2}
MAX_BLOB = 32 * 1024 * 1024

def unique(pairs):
    out = {}
    for k, v in pairs:
        if k in out:
            raise ValueError("duplicate JSON key")
        out[k] = v
    return out

def reject_constant(s):
    raise ValueError("nonfinite JSON constant")

def reconcile(blob, raw_start, raw_finish, raw_uv, raw_indices):
    """All raw sidecars must originate from the same frozen capture.
    Index sidecar is explicitly signed int32 little endian, not JSON-repacked.
    Returns byte-consistency receipt only; feed unchanged blob to build_reference.
    """
    if type(blob) is not bytes or not 0 < len(blob) <= MAX_BLOB:
        raise ValueError("geometry blob size/type")
    g = json.loads(blob.decode("utf-8"), object_pairs_hook=unique,
                   parse_constant=reject_constant)
    if type(g) is not dict or set(g) != {
        "pose_id", "lod_pair", "contract", "exporter_revision", "precision",
        "vertex_keys", "start", "finish", "uv", "indices"
    }:
        raise ValueError("geometry fields")
    precision = g["precision"]
    if precision == "binary32":
        width, fmt = 4, "<f"
    elif precision == "binary64":
        width, fmt = 8, "<d"
    else:
        raise ValueError("precision")
    keys = g["vertex_keys"]
    if type(keys) is not list or not 0 < len(keys) <= 65536:
        raise ValueError("vertex count")
    n = len(keys)
    sidecars = dict(start=raw_start, finish=raw_finish, uv=raw_uv,
                    indices=raw_indices)
    for field, dim in FIELDS.items():
        raw, rows = sidecars[field], g[field]
        if type(raw) is not bytes or len(raw) != n * dim * width:
            raise ValueError(field + " byte length/type")
        if type(rows) is not list or len(rows) != n:
            raise ValueError(field + " row count")
        for i, row in enumerate(rows):
            if type(row) is not list or len(row) != dim:
                raise ValueError(field + " row width")
            for j, expected in enumerate(row):
                offset = (i * dim + j) * width
                chunk = raw[offset:offset + width]
                # Compare bits, not floats: signed zero must remain distinct.
                if type(expected) is not str or expected != chunk.hex():
                    raise ValueError(f"{field}[{i}][{j}] bit mismatch")
                if not math.isfinite(struct.unpack(fmt, chunk)[0]):
                    raise ValueError(field + " nonfinite scalar")
    ix = g["indices"]
    if (type(ix) is not list or not 0 < len(ix) <= 30720 or len(ix) % 3
            or any(type(i) is not int or not 0 <= i < n for i in ix)):
        raise ValueError("index list")
    if type(raw_indices) is not bytes or len(raw_indices) != 4 * len(ix):
        raise ValueError("index byte length/type")
    if any(i != pair[0] for i, pair in zip(ix, struct.iter_unpack("<i", raw_indices))):
        raise ValueError("index bit mismatch")
    return dict(status="sidecars_match_only", precision=precision,
                vertex_count=n, index_count=len(ix),
                geometry_sha256=hashlib.sha256(blob).hexdigest(),
                raw_sha256={k: hashlib.sha256(v).hexdigest() for k, v in sidecars.items()})

def fixture():
    for fmt, width, precision in (("<f", 4, "binary32"), ("<d", 8, "binary64")):
        pack = lambda x: struct.pack(fmt, x)
        tiny = b"\x01" + b"\x00" * (width - 1)
        start = pack(-0.0) + tiny + pack(0.1) + b"".join(map(pack, [0,1,0,1,0,0]))
        finish = b"".join(map(pack, [0,0,0,0,2,0,1,0,0]))
        uv = b"".join(map(pack, [0,0,0,1,1,0]))
        ix = struct.pack("<3i", 0,1,2)
        def rows(raw, dim):
            return [[raw[(i*dim+j)*width:(i*dim+j+1)*width].hex()
                     for j in range(dim)] for i in range(3)]
        g = dict(pose_id="half", lod_pair=[0,1],
                 contract="petal-qUV-bernstein-clockwise-meters-uniform-face-v1",
                 exporter_revision="export-v1", precision=precision,
                 vertex_keys=[["p0","upper",str(i)] for i in range(3)],
                 start=rows(start,3), finish=rows(finish,3), uv=rows(uv,2), indices=[0,1,2])
        blob = json.dumps(g).encode()
        args = (blob,start,finish,uv,ix)
        assert reconcile(*args)["status"] == "sidecars_match_only"
        assert reconcile(*args) == reconcile(*args)
        # Signed zero, smallest subnormal, length, endpoint swap, topology order,
        # nonfinite with internally matching JSON, duplicate field.
        inf = pack(float("inf")) + start[width:]
        bad_g = dict(g, start=rows(inf,3))
        cases = [
            (blob,pack(0.0)+start[width:],finish,uv,ix),
            (blob,start[:width]+pack(0.0)+start[2*width:],finish,uv,ix),
            (blob,start[:-1],finish,uv,ix),
            (blob,finish,start,uv,ix),
            (blob,start,finish,uv,struct.pack("<3i",0,2,1)),
            (json.dumps(bad_g).encode(),inf,finish,uv,ix),
            (blob[:-1]+b',"precision":"binary32"}',start,finish,uv,ix),
            (blob,start,finish,uv,ix+b"\x00"),
        ]
        for case in cases:
            try:
                reconcile(*case)
            except ValueError:
                pass
            else:
                raise AssertionError("expected rejection")
    print("4 positive assertions and 16 expected rejections")

if __name__ == "__main__":
    fixture()
