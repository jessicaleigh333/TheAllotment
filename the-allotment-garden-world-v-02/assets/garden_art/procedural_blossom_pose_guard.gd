extends RefCounted
## Issue #61 comment 7799337140. Standalone untested visual-only guard.
# Both pose and batch_box must be in the SAME batch-local coordinates.
# margin_local is a reserve INSIDE batch_box for numeric/shader allowances.
static func valid_box(box: AABB) -> bool:
    return box.position.is_finite() and box.size.is_finite() and box.end.is_finite() and box.size.x >= 0.0 and box.size.y >= 0.0 and box.size.z >= 0.0

static func fits(mesh_box: AABB, pose: Transform3D, batch_box: AABB, margin_local: float = 0.0) -> bool:
    if not valid_box(mesh_box) or not valid_box(batch_box) or not pose.is_finite():
        return false
    if not is_finite(margin_local) or margin_local < 0.0:
        return false
    if batch_box.size.x <= 2.0 * margin_local or batch_box.size.y <= 2.0 * margin_local or batch_box.size.z <= 2.0 * margin_local:
        return false
    # Transform in this order: pose * AABB, NOT AABB * pose.
    var actual: AABB = pose * mesh_box
    if not valid_box(actual):
        return false
    var usable := batch_box.grow(-margin_local)
    if not valid_box(usable):
        return false
    # Inclusive faces; no outward epsilon that would accept escaped geometry.
    return actual.position.x >= usable.position.x and actual.position.y >= usable.position.y and actual.position.z >= usable.position.z and actual.end.x <= usable.end.x and actual.end.y <= usable.end.y and actual.end.z <= usable.end.z
