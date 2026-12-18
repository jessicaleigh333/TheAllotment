extends RefCounted
## Issue #61 comment 7828765077. Standalone candidate; not executed.
# Independently supplied eligible, full-resolution triangles in rebased organ-local meters.
# triangle_slots uses triangle ordinals, not index-buffer offsets.
static func audit(vertices: PackedVector3Array, normals: PackedVector3Array,
        indices: PackedInt32Array, roots: PackedVector3Array,
        directions: PackedVector3Array, triangle_slots: PackedInt32Array,
        tolerance_m: float = 1e-7) -> Dictionary:
    if vertices.is_empty() or vertices.size() > 250000 or normals.size() != vertices.size() or indices.is_empty() or indices.size() > 750000 or indices.size() % 3 != 0:
        return {"ok": false, "reason": "surface_arrays"}
    if roots.size() > 4096 or directions.size() != roots.size() or triangle_slots.size() != roots.size():
        return {"ok": false, "reason": "root_arrays"}
    if not is_finite(tolerance_m) or tolerance_m <= 0.0 or tolerance_m > 1e-5:
        return {"ok": false, "reason": "tolerance"}
    for i in range(vertices.size()):
        if not vertices[i].is_finite() or vertices[i].length() > 10.0 or not normals[i].is_finite() or absf(normals[i].length() - 1.0) > 0.001:
            return {"ok": false, "reason": "surface_vertex", "vertex": i}
    for idx in indices:
        if idx < 0 or idx >= vertices.size():
            return {"ok": false, "reason": "surface_index"}
    for k in range(roots.size()):
        var tri := triangle_slots[k]
        var p := roots[k]
        var direction := directions[k]
        if tri < 0 or tri >= indices.size() / 3 or not p.is_finite() or p.length() > 10.0 or not direction.is_finite() or absf(direction.length() - 1.0) > 0.001:
            return {"ok": false, "reason": "root_input", "slot": k}
        var ia := indices[3 * tri]
        var ib := indices[3 * tri + 1]
        var ic := indices[3 * tri + 2]
        var a := vertices[ia]
        var ab := vertices[ib] - a
        var ac := vertices[ic] - a
        var scale := maxf(ab.length(), ac.length())
        if scale < 1e-8:
            return {"ok": false, "reason": "degenerate", "slot": k}
        # Scale the local triangle before computing the Gram determinant.
        var u := ab / scale
        var v := ac / scale
        var w := (p - a) / scale
        var uu := u.dot(u)
        var uv := u.dot(v)
        var vv := v.dot(v)
        var det := uu * vv - uv * uv
        if det <= 1e-6:
            return {"ok": false, "reason": "ill_conditioned_triangle", "slot": k}
        var b := (vv * w.dot(u) - uv * w.dot(v)) / det
        var c := (uu * w.dot(v) - uv * w.dot(u)) / det
        var weights := Vector3(1.0 - b - c, b, c)
        if not weights.is_finite():
            return {"ok": false, "reason": "weights", "slot": k}
        # Reconstruct a genuine convex combination even at a numerically noisy edge.
        weights = Vector3(maxf(weights.x, 0.0), maxf(weights.y, 0.0), maxf(weights.z, 0.0))
        weights /= weights.x + weights.y + weights.z
        var witness := a + ab * weights.y + ac * weights.z
        var distance_m := p.distance_to(witness)
        if not is_finite(distance_m) or distance_m > tolerance_m:
            return {"ok": false, "reason": "off_surface", "slot": k, "triangle": tri, "distance_m": distance_m}
        var n := normals[ia] * weights.x + normals[ib] * weights.y + normals[ic] * weights.z
        if n.length_squared() < 1e-8 or n.normalized().distance_to(direction.normalized()) > 0.001:
            return {"ok": false, "reason": "surface_normal", "slot": k, "triangle": tri}
    return {"ok": true, "checked": roots.size()}
