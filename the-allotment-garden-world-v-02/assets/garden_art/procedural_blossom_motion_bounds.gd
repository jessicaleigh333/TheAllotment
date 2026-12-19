extends RefCounted
## Issue #61 comment 7796853606. Untested standalone candidate.
# origin_world: conservative world-space AABB of ALL permitted petal pivots.
# max_world_scale: upper bound on the largest singular value of each
# world pose basis (max absolute axis scale for rotation * diagonal scale).
# extra_world_m: extra radial world displacement not already in origin_world.
static func compute(mesh_box: AABB, origin_world: AABB,
        batch_to_world: Transform3D, max_world_scale: float,
        extra_world_m: float = 0.0, local_pad: float = 0.001) -> Dictionary:
    for box in [mesh_box, origin_world]:
        if not box.position.is_finite() or not box.size.is_finite():
            return {"ok": false}
        if box.size.x < 0 or box.size.y < 0 or box.size.z < 0:
            return {"ok": false}
    if not batch_to_world.is_finite():
        return {"ok": false}
    var det := batch_to_world.basis.determinant()
    if not is_finite(det) or det == 0.0:
        return {"ok": false}
    if not is_finite(max_world_scale) or max_world_scale <= 0.0:
        return {"ok": false}
    if not is_finite(extra_world_m) or extra_world_m < 0.0:
        return {"ok": false}
    if not is_finite(local_pad) or local_pad <= 0.0:
        return {"ok": false}
    var radius := 0.0
    for i in range(8):
        # Radius about the actual mesh pivot, NOT the AABB center.
        radius = maxf(radius, mesh_box.get_endpoint(i).length())
    radius = radius * max_world_scale + extra_world_m
    if not is_finite(radius):
        return {"ok": false}
    var expanded := origin_world.grow(radius)
    var inverse := batch_to_world.affine_inverse()
    if not inverse.is_finite():
        return {"ok": false}
    var result := AABB()
    for i in range(8):
        var p := inverse * expanded.get_endpoint(i)
        if not p.is_finite():
            return {"ok": false}
        if i == 0:
            result = AABB(p, Vector3.ZERO)
        else:
            result = result.expand(p)
    result = result.grow(local_pad)
    if not result.position.is_finite() or not result.size.is_finite() or not result.end.is_finite():
        return {"ok": false}
    if result.size.x <= 0 or result.size.y <= 0 or result.size.z <= 0:
        return {"ok": false}
    return {"ok": true, "bounds": result}
