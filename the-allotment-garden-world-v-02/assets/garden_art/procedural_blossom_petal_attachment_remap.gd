extends RefCounted
## Issue #61 comment 7844256139. Standalone candidate; Godot not executed.
# Current root sampler returns triangle ordinals but not barycentric weights.
# Caller must supply verified material-space weights; never infer them from a different mesh.
# Only for the exact shared-edge subdivision ordering in #7842531475.
# Original face ordinal, not raw index offset. Preserve the original root ID.
static func remap(face: int, weights: PackedFloat64Array, from_level: int, to_level: int) -> Dictionary:
    if from_level < 0 or to_level < from_level or to_level > 5:
        return {"ok": false, "reason": "level"}
    var face_count := 10
    for i in range(from_level):
        face_count *= 4
    if face < 0 or face >= face_count or weights.size() != 3:
        return {"ok": false, "reason": "face_or_weight_count"}
    var a := weights[0]
    var b := weights[1]
    var c := weights[2]
    if not is_finite(a) or not is_finite(b) or not is_finite(c):
        return {"ok": false, "reason": "finite"}
    if minf(a,minf(b,c)) < 0.0 or maxf(a,maxf(b,c)) > 1.0 or absf(a+b+c-1.0) > 1e-6:
        return {"ok": false, "reason": "simplex"}
    # Normalize accepted input once; use scalar double precision.
    var total := a+b+c
    a /= total
    b /= total
    c /= total
    for i in range(from_level,to_level):
        var child := 3
        var next := PackedFloat64Array([1.0-2.0*c,1.0-2.0*a,1.0-2.0*b])
        # Midpoint ties use A, B, C, then center, deterministically.
        if a >= 0.5:
            child = 0
            next = PackedFloat64Array([2.0*a-1.0,2.0*b,2.0*c])
        elif b >= 0.5:
            child = 1
            next = PackedFloat64Array([2.0*a,2.0*b-1.0,2.0*c])
        elif c >= 0.5:
            child = 2
            next = PackedFloat64Array([2.0*a,2.0*b,2.0*c-1.0])
        face = face*4+child
        a = next[0]
        b = next[1]
        c = next[2]
    if minf(a,minf(b,c)) < 0.0 or absf(a+b+c-1.0) > 1e-5:
        return {"ok": false, "reason": "numeric_drift"}
    total = a+b+c
    return {"ok": true, "triangle_id": face,
        "barycentric": PackedFloat64Array([a/total,b/total,c/total])}
