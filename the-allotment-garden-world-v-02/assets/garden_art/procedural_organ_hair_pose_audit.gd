extends RefCounted
# Independent ordered root/pose audit for centered unit +Y cones.
# All positions in rebased organ-local meters; IDs unique within this organ.
static func audit(expected_ids: PackedStringArray, roots: PackedVector3Array,
        normals: PackedVector3Array, pose_ids: PackedStringArray,
        poses: Array[Transform3D], length_m: float, radius_m: float) -> Dictionary:
    var count := expected_ids.size()
    if count > 4096 or roots.size() != count or normals.size() != count or pose_ids.size() != count or poses.size() != count:
        return {"ok": false, "reason": "count"}
    if not is_finite(length_m) or not is_finite(radius_m) or length_m < 1e-6 or length_m > 0.1 or radius_m < 1e-7 or radius_m > length_m * 0.5:
        return {"ok": false, "reason": "dimensions"}
    var seen := {}
    for i in range(count):
        var id := expected_ids[i]
        if id.is_empty() or seen.has(id) or pose_ids[i] != id:
            return {"ok": false, "reason": "identity", "slot": i}
        seen[id] = true
        var p := roots[i]
        var n := normals[i]
        var t := poses[i]
        if not p.is_finite() or not n.is_finite() or not t.origin.is_finite() or not t.basis.x.is_finite() or not t.basis.y.is_finite() or not t.basis.z.is_finite():
            return {"ok": false, "reason": "nonfinite", "slot": i}
        if absf(n.length() - 1.0) > 0.001:
            return {"ok": false, "reason": "normal", "slot": i}
        n = n.normalized()
        # Divide by expected dimensions before checking rotation; raw determinants
        # of microscopic scaled bases are too small for a fixed absolute threshold.
        var x := t.basis.x / radius_m
        var y := t.basis.y / length_m
        var z := t.basis.z / radius_m
        if not x.is_finite() or not y.is_finite() or not z.is_finite():
            return {"ok": false, "reason": "scaled_basis", "slot": i}
        if absf(x.length() - 1.0) > 0.001 or absf(y.length() - 1.0) > 0.001 or absf(z.length() - 1.0) > 0.001:
            return {"ok": false, "reason": "scale", "slot": i}
        if absf(x.dot(y)) > 0.001 or absf(x.dot(z)) > 0.001 or absf(y.dot(z)) > 0.001 or x.cross(y).dot(z) < 0.997:
            return {"ok": false, "reason": "shear_or_reflection", "slot": i}
        if y.distance_to(n) > 0.001:
            return {"ok": false, "reason": "direction", "slot": i}
        var base := t * Vector3(0.0, -0.5, 0.0)
        var tip := t * Vector3(0.0, 0.5, 0.0)
        var target := p + n * length_m
        if not base.is_finite() or not tip.is_finite() or not target.is_finite():
            return {"ok": false, "reason": "endpoint_nonfinite", "slot": i}
        # Engineering tolerance; rebase or use higher precision if roots are large.
        var tol := minf(1e-7, length_m * 0.01)
        if base.distance_to(p) > tol or tip.distance_to(target) > tol:
            return {"ok": false, "reason": "attachment", "slot": i}
    return {"ok": true, "checked": count}
