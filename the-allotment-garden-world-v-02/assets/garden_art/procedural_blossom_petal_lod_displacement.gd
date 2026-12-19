extends RefCounted
## Issue #61 comment 7845997803; unexecuted offline diagnostic.
# Offline diagnostic for the exact ordered midpoint refinement in #7842531475.
# Weights are relative to a triangle's three ordered vertices.
const CHILD := [
    [Vector3(1,0,0), Vector3(0.5,0.5,0), Vector3(0.5,0,0.5)],
    [Vector3(0.5,0.5,0), Vector3(0,1,0), Vector3(0,0.5,0.5)],
    [Vector3(0.5,0,0.5), Vector3(0,0.5,0.5), Vector3(0,0,1)],
    [Vector3(0.5,0.5,0), Vector3(0,0.5,0.5), Vector3(0.5,0,0.5)]
]

static func _count(level: int) -> int:
    var n := 10
    for step in range(level):
        n *= 4
    return n

static func _valid(p: PackedVector3Array, uv: PackedVector2Array, ix: PackedInt32Array, level: int) -> bool:
    if p.is_empty() or p.size() > 65536 or uv.size() != p.size() or ix.size() != 3*_count(level):
        return false
    for k in range(p.size()):
        if not p[k].is_finite() or not uv[k].is_finite():
            return false
    for k in range(0,ix.size(),3):
        var a := ix[k]
        var b := ix[k+1]
        var c := ix[k+2]
        if mini(a,mini(b,c)) < 0 or maxi(a,maxi(b,c)) >= p.size() or a == b or b == c or a == c:
            return false
    return true

static func audit(coarse: PackedVector3Array, coarse_uv: PackedVector2Array, ci: PackedInt32Array,
        fine: PackedVector3Array, fine_uv: PackedVector2Array, fi: PackedInt32Array,
        from_level: int, to_level: int, uv_eps: float = 1e-6) -> Dictionary:
    if from_level < 0 or to_level <= from_level or to_level > 5 or not is_finite(uv_eps) or uv_eps < 0.0 or uv_eps > 1e-5:
        return {"ok": false, "reason": "levels_or_tolerance"}
    if not _valid(coarse,coarse_uv,ci,from_level) or not _valid(fine,fine_uv,fi,to_level):
        return {"ok": false, "reason": "arrays"}
    var max_m := 0.0
    var max_uv := 0.0
    var worst_face := -1
    var worst_corner := -1
    for face in range(_count(to_level)):
        var parent := face
        for depth in range(to_level-from_level):
            parent = floori(parent/4.0)
        var a := ci[3*parent]
        var b := ci[3*parent+1]
        var c := ci[3*parent+2]
        for corner in range(3):
            var w := Vector3.ZERO
            w[corner] = 1.0
            var child_face := face
            for depth in range(to_level-from_level):
                var basis_weights: Array = CHILD[child_face % 4]
                w = basis_weights[0]*w.x + basis_weights[1]*w.y + basis_weights[2]*w.z
                child_face = floori(child_face/4.0)
            var j := fi[3*face+corner]
            var expected_uv := coarse_uv[a]*w.x + coarse_uv[b]*w.y + coarse_uv[c]*w.z
            var uv_err := expected_uv.distance_to(fine_uv[j])
            if not is_finite(uv_err) or uv_err > uv_eps:
                return {"ok": false, "reason": "material_coordinate_mismatch", "face": face, "corner": corner}
            max_uv = maxf(max_uv,uv_err)
            var expected := coarse[a]*w.x + coarse[b]*w.y + coarse[c]*w.z
            var d := expected.distance_to(fine[j])
            if not is_finite(d):
                return {"ok": false, "reason": "nonfinite_displacement"}
            if worst_face < 0 or d > max_m:
                max_m = d
                worst_face = face
                worst_corner = corner
    return {"ok": true, "max_displacement_m": max_m, "max_uv_error": max_uv,
        "worst_face": worst_face, "worst_corner": worst_corner, "corner_checks": fi.size()}
