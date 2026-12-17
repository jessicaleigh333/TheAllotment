extends RefCounted
## Issue #61 comment 7795755807. Standalone, untested visual-only adapter.
# Dedicated sparse render storage, one adapter per pool/controller lifetime.
const HIDDEN := Color(0, 0, 0, 0)
var _pool: RefCounted
var _batch: MultiMesh
var _capacity := 0

# Call before assigning the returned resource to a visible MultiMeshInstance3D.
# Capacity must equal the existing logical pool's actual capacity.
func setup(pool: RefCounted, petal_mesh: Mesh, capacity: int,
        local_bounds: AABB) -> MultiMesh:
    if _batch != null or pool == null or petal_mesh == null:
        return null
    if capacity <= 0 or capacity > 4096:
        return null
    if not local_bounds.position.is_finite() or not local_bounds.size.is_finite():
        return null
    if local_bounds.size.x <= 0 or local_bounds.size.y <= 0 or local_bounds.size.z <= 0:
        return null
    if not pool.has_method("slot_for") or not pool.has_method("release") or not pool.has_method("clear"):
        return null
    _pool = pool
    _capacity = capacity
    _batch = MultiMesh.new()
    _batch.transform_format = MultiMesh.TRANSFORM_3D
    _batch.use_custom_data = true
    _batch.mesh = petal_mesh
    _batch.instance_count = capacity
    _batch.visible_instance_count = 0
    _batch.custom_aabb = local_bounds
    for i in range(capacity):
        _batch.set_instance_transform(i, Transform3D.IDENTITY)
        _batch.set_instance_custom_data(i, HIDDEN)
    # Sparse slots need the full index range; shader hides unused slots.
    _batch.visible_instance_count = capacity
    return _batch

func _live_slot(token: int) -> int:
    if _batch == null or token <= 0:
        return -1
    var slot := int(_pool.call("slot_for", token))
    return slot if slot >= 0 and slot < _capacity else -1

# Pose must already be converted to the batch node's LOCAL coordinates.
func publish(token: int, pose: Transform3D, opacity: float) -> bool:
    var slot := _live_slot(token)
    if slot < 0:
        return false
    if not pose.is_finite() or not is_finite(opacity):
        _batch.set_instance_custom_data(slot, HIDDEN)
        return false
    var alpha := clampf(opacity, 0.0, 1.0)
    _batch.set_instance_transform(slot, pose)
    _batch.set_instance_custom_data(slot, Color(alpha, 0, 0, 0))
    return true

# Exclusive retirement path: hide before logical release, no await/callback.
func retire(token: int) -> bool:
    var slot := _live_slot(token)
    if slot < 0:
        return false
    _batch.set_instance_custom_data(slot, HIDDEN)
    _batch.set_instance_transform(slot, Transform3D.IDENTITY)
    return _pool.call("release", token) == true

# Hide everything before invalidating leases; pool retains monotonic tokens.
func clear() -> void:
    if _batch == null:
        return
    for i in range(_capacity):
        _batch.set_instance_custom_data(i, HIDDEN)
        _batch.set_instance_transform(i, Transform3D.IDENTITY)
    _pool.call("clear")
