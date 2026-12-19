extends RefCounted
## Issue #61 comment 7832012623. Untested standalone candidate.
# Audit the actual shared mesh against independently authored finite shaft capsules.
# All poses, roots and tips must be in the SAME rebased metric frame.
static func audit(mesh: Mesh, poses: Array[Transform3D], roots: PackedVector3Array,
        tips: PackedVector3Array, radii: PackedFloat64Array, expected_slots: int,
        margin_m: float = 1e-7) -> Dictionary:
    if mesh == null or expected_slots < 0 or expected_slots > 4096 or poses.size() != expected_slots or roots.size() != expected_slots or tips.size() != expected_slots or radii.size() != expected_slots:
        return {"ok": false, "reason": "manifest_or_mesh"}
    if not is_finite(margin_m) or margin_m < 0.0 or margin_m > 0.001:
        return {"ok": false, "reason": "margin"}
    var surfaces: Array[PackedVector3Array] = []
    var vertex_count := 0
    var surface_count := mesh.get_surface_count()
    if surface_count < 1 or surface_count > 64:
        return {"ok": false, "reason": "surfaces"}
    for s in range(surface_count):
        var arrays := mesh.surface_get_arrays(s)
        if arrays.size() != Mesh.ARRAY_MAX or not (arrays[Mesh.ARRAY_VERTEX] is PackedVector3Array):
            return {"ok": false, "reason": "vertex_array", "surface": s}
        var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
        if vertices.is_empty() or vertices.size() > 4096 - vertex_count:
            return {"ok": false, "reason": "shared_vertex_budget", "surface": s}
        for v in vertices:
            if not v.is_finite():
                return {"ok": false, "reason": "nonfinite_vertex", "surface": s}
        surfaces.append(vertices)
        vertex_count += vertices.size()
    var required := vertex_count * expected_slots
    if required > 2000000:
        return {"ok": false, "reason": "audit_budget", "required": required}
    var checked := 0
    var max_distances := PackedFloat64Array()
    for i in range(expected_slots):
        var a := roots[i]
        var b := tips[i]
        var radius := radii[i]
        var pose := poses[i]
        if not a.is_finite() or not b.is_finite() or a.length() > 0.1 or b.length() > 0.1 or not is_finite(radius) or radius <= 0.0 or radius > 0.01 or radius < margin_m or not pose.is_finite():
            return {"ok": false, "reason": "witness", "slot": i}
        # Scalar float calculations avoid squared microscopic length cutoff.
        var dx: float = float(b.x) - float(a.x)
        var dy: float = float(b.y) - float(a.y)
        var dz: float = float(b.z) - float(a.z)
        var dd := dx*dx + dy*dy + dz*dz
        if dd < 1e-16:
            return {"ok": false, "reason": "short_axis", "slot": i}
        var maximum := 0.0
        for s in range(surfaces.size()):
            for j in range(surfaces[s].size()):
                var p := pose * surfaces[s][j]
                if not p.is_finite() or p.length() > 0.1:
                    return {"ok": false, "reason": "transformed_vertex", "slot": i, "surface": s, "vertex": j}
                var x: float = float(p.x) - float(a.x)
                var y: float = float(p.y) - float(a.y)
                var z: float = float(p.z) - float(a.z)
                var u := clampf((x*dx + y*dy + z*dz)/dd, 0.0, 1.0)
                var ex := x - u*dx
                var ey := y - u*dy
                var ez := z - u*dz
                var distance := sqrt(ex*ex + ey*ey + ez*ez)
                checked += 1
                if distance + margin_m > radius:
                    return {"ok": false, "reason": "radius_underbound", "slot": i, "surface": s, "vertex": j, "distance_m": distance, "required_radius_m": distance + margin_m, "checked": checked}
                maximum = maxf(maximum, distance)
        max_distances.append(maximum)
    return {"ok": true, "checked": checked, "required": required, "max_distances_m": max_distances}
