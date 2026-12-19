extends RefCounted
## Issue #61 comment 7826451716. Untested shared instance audit.
# Audit all full-resolution shared hair instances against one organ-local AABB.
# Never expand into one mesh/component per hair. Call at build/revision time.
static func audit(mesh: Mesh, poses: Array[Transform3D], expected_slots: int,
        bounds: AABB, epsilon_m: float = 1e-7) -> Dictionary:
    if mesh == null or expected_slots < 0 or expected_slots > 4096 or poses.size() != expected_slots:
        return {"ok": false, "reason": "slot_count_or_mesh"}
    if not bounds.position.is_finite() or not bounds.size.is_finite() or not bounds.end.is_finite():
        return {"ok": false, "reason": "bounds"}
    if bounds.size.x < 0 or bounds.size.y < 0 or bounds.size.z < 0:
        return {"ok": false, "reason": "bounds_size"}
    if not is_finite(epsilon_m) or epsilon_m < 0.0 or epsilon_m > 1e-5:
        return {"ok": false, "reason": "tolerance"}
    var lo := bounds.position - Vector3.ONE * epsilon_m
    var hi := bounds.end + Vector3.ONE * epsilon_m
    if not lo.is_finite() or not hi.is_finite():
        return {"ok": false, "reason": "expanded_bounds"}
    var surfaces: Array[PackedVector3Array] = []
    var per_instance := 0
    var count := mesh.get_surface_count()
    if count <= 0 or count > 64:
        return {"ok": false, "reason": "surface_count"}
    for s in range(count):
        var arrays := mesh.surface_get_arrays(s)
        if arrays.size() != Mesh.ARRAY_MAX or not (arrays[Mesh.ARRAY_VERTEX] is PackedVector3Array):
            return {"ok": false, "reason": "vertex_array", "surface": s}
        var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
        if vertices.is_empty() or vertices.size() > 4096 - per_instance:
            return {"ok": false, "reason": "shared_mesh_vertex_budget", "surface": s}
        for v in vertices:
            if not v.is_finite():
                return {"ok": false, "reason": "nonfinite_vertex", "surface": s}
        per_instance += vertices.size()
        surfaces.append(vertices)
    var required := per_instance * expected_slots
    if required > 2000000:
        return {"ok": false, "reason": "audit_budget", "required": required}
    var checked := 0
    for slot in range(poses.size()):
        var t := poses[slot]
        if not t.origin.is_finite() or not t.basis.x.is_finite() or not t.basis.y.is_finite() or not t.basis.z.is_finite():
            return {"ok": false, "reason": "pose", "slot": slot}
        for s in range(surfaces.size()):
            for j in range(surfaces[s].size()):
                var p := t * surfaces[s][j]
                if not p.is_finite() or p.x < lo.x or p.y < lo.y or p.z < lo.z or p.x > hi.x or p.y > hi.y or p.z > hi.z:
                    return {"ok": false, "reason": "outside_or_nonfinite", "slot": slot, "surface": s, "vertex": j, "checked": checked}
                checked += 1
    return {"ok": true, "slots": expected_slots, "checked": checked, "required": required}
