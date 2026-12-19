extends RefCounted
# Prepare once per unchanged batch transform; use the same snapshot for bounds
# and publication. Never reuse a snapshot after a parent transform changes.
static func prepare(batch_to_world: Transform3D, condition_limit: float = 10000.0) -> Dictionary:
    if not batch_to_world.is_finite() or not is_finite(condition_limit) or condition_limit < 3.0:
        return {"ok": false}
    var b := batch_to_world.basis
    var det := b.determinant()
    if not is_finite(det) or det == 0.0:
        return {"ok": false}
    var inv := batch_to_world.affine_inverse()
    if not inv.is_finite():
        return {"ok": false}
    var n := sqrt(b.x.length_squared() + b.y.length_squared() + b.z.length_squared())
    var ib := inv.basis
    var ni := sqrt(ib.x.length_squared() + ib.y.length_squared() + ib.z.length_squared())
    var condition := n * ni
    if not is_finite(condition) or condition > condition_limit:
        return {"ok": false}
    return {"ok": true, "world_to_batch": inv}

# For an accepted snapshot, preserve the full affine pose (including scale).
# No orthonormalization: that would distort geometry under nonuniform parents.
static func local_pose(snapshot: Dictionary, world_pose: Transform3D) -> Dictionary:
    if snapshot.get("ok", false) != true or not world_pose.is_finite():
        return {"ok": false}
    var inv: Transform3D = snapshot["world_to_batch"]
    var pose := inv * world_pose
    if not pose.is_finite():
        return {"ok": false}
    return {"ok": true, "pose": pose}
