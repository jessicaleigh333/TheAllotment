extends RefCounted
## Issue #61 comment 7847578796; unexecuted fixed-pose endpoint candidate.
# Position-only CPU reference for a fixed-pose nested petal transition.
const CHILD := [
    [Vector3(1,0,0),Vector3(.5,.5,0),Vector3(.5,0,.5)],
    [Vector3(.5,.5,0),Vector3(0,1,0),Vector3(0,.5,.5)],
    [Vector3(.5,0,.5),Vector3(0,.5,.5),Vector3(0,0,1)],
    [Vector3(.5,.5,0),Vector3(0,.5,.5),Vector3(.5,0,.5)]
]

static func _faces(level: int) -> int:
    var n := 10
    for step in range(level):
        n *= 4
    return n

static func _valid(p: PackedVector3Array, uv: PackedVector2Array, ix: PackedInt32Array, level: int) -> bool:
    if p.is_empty() or p.size() > 65536 or uv.size() != p.size() or ix.size() != 3*_faces(level):
        return false
    for i in range(p.size()):
        if not p[i].is_finite() or not uv[i].is_finite():
            return false
    for i in range(0,ix.size(),3):
        var a := ix[i]
        var b := ix[i+1]
        var c := ix[i+2]
        if mini(a,mini(b,c)) < 0 or maxi(a,maxi(b,c)) >= p.size() or a == b or b == c or a == c:
            return false
    return true

# Caller must independently verify canonical ordered topology, matching pose,
# UV revision, organ/frame IDs and immutable snapshots before use.
static func prepare(cp: PackedVector3Array, cu: PackedVector2Array, ci: PackedInt32Array,
        fp: PackedVector3Array, fu: PackedVector2Array, fi: PackedInt32Array,
        low: int, high: int, join_eps_m: float, uv_eps: float = 1e-6) -> Dictionary:
    if low < 0 or high <= low or high > 5 or not is_finite(join_eps_m) or join_eps_m < 0.0 or not is_finite(uv_eps) or uv_eps < 0.0 or uv_eps > 1e-5:
        return {"ok":false,"reason":"levels_or_tolerance"}
    if not _valid(cp,cu,ci,low) or not _valid(fp,fu,fi,high):
        return {"ok":false,"reason":"arrays"}
    var start := PackedVector3Array()
    var seen := PackedByteArray()
    start.resize(fp.size())
    seen.resize(fp.size())
    seen.fill(0)
    var max_join := 0.0
    for face in range(_faces(high)):
        for corner in range(3):
            var w := Vector3.ZERO
            w[corner] = 1.0
            var parent := face
            for depth in range(high-low):
                var basis_weights: Array = CHILD[parent % 4]
                w = basis_weights[0]*w.x + basis_weights[1]*w.y + basis_weights[2]*w.z
                parent = floori(parent/4.0)
            var a := ci[3*parent]
            var b := ci[3*parent+1]
            var c := ci[3*parent+2]
            var j := fi[3*face+corner]
            var uv_expected := cu[a]*w.x + cu[b]*w.y + cu[c]*w.z
            if not uv_expected.is_finite() or uv_expected.distance_to(fu[j]) > uv_eps:
                return {"ok":false,"reason":"uv_mismatch","vertex":j}
            var p := cp[a]*w.x + cp[b]*w.y + cp[c]*w.z
            if not p.is_finite():
                return {"ok":false,"reason":"nonfinite_start"}
            if seen[j] != 0:
                var err := p.distance_to(start[j])
                if not is_finite(err) or err > join_eps_m:
                    return {"ok":false,"reason":"shared_vertex_disagreement","vertex":j}
                max_join = maxf(max_join,err)
            else:
                start[j] = p
                seen[j] = 1
    if seen.has(0):
        return {"ok":false,"reason":"unreferenced_vertex"}
    return {"ok":true,"start":start,"end":fp.duplicate(),"max_join_m":max_join,
        "uv":fu.duplicate(),"indices":fi.duplicate()}

# Use the fine topology throughout; blend=0 is coarse-shaped, blend=1 fine.
static func sample(start: PackedVector3Array, finish: PackedVector3Array, blend: float) -> Dictionary:
    if start.is_empty() or start.size() > 65536 or start.size() != finish.size() or not is_finite(blend) or blend < 0.0 or blend > 1.0:
        return {"ok":false,"reason":"sample_inputs"}
    var out := PackedVector3Array()
    out.resize(start.size())
    for i in range(start.size()):
        if not start[i].is_finite() or not finish[i].is_finite():
            return {"ok":false,"reason":"nonfinite_input"}
        if blend == 0.0:
            out[i] = start[i]
        elif blend == 1.0:
            out[i] = finish[i]
        else:
            out[i] = start[i].lerp(finish[i],blend)
        if not out[i].is_finite():
            return {"ok":false,"reason":"nonfinite_output"}
    return {"ok":true,"positions":out}
