extends SceneTree
## Issue #61 comment 7795755807. Unexecuted render-resource regression fixture.
## Run with real rendering backend, NOT --headless (dummy renderer readbacks).
const Pool := preload("res://assets/garden_art/procedural_blossom_slot_pool.gd")
const Adapter := preload("res://assets/garden_art/procedural_blossom_render_adapter.gd")
var failures := 0

func _initialize() -> void:
    call_deferred("verify")

func check(label: String, condition: bool) -> void:
    if not condition:
        failures += 1
        push_error(label)

func alpha_is(batch: MultiMesh, slot: int, value: float) -> bool:
    return absf(batch.get_instance_custom_data(slot).r - value) < 0.002

func verify() -> void:
    if DisplayServer.get_name().to_lower() == "headless":
        push_error("Real rendering backend required for MultiMesh readback; not tested.")
        quit(2)
        return
    var pool := Pool.new(3)
    var adapter := Adapter.new()
    var bounds := AABB(Vector3(-10, -10, -10), Vector3(20, 20, 20))
    check("pre-setup publish rejected", not adapter.publish(1, Transform3D.IDENTITY, 1.0))
    check("pre-setup retire rejected", not adapter.retire(1))
    adapter.clear()
    check("invalid capacity", adapter.setup(pool, BoxMesh.new(), 0, bounds) == null)
    check("invalid bounds", adapter.setup(pool, BoxMesh.new(), 3, AABB()) == null)
    var batch := adapter.setup(pool, BoxMesh.new(), 3, bounds)
    if batch == null:
        push_error("Batch setup failed")
        quit(1)
        return
    check("repeat setup rejected", adapter.setup(pool, BoxMesh.new(), 3, bounds) == null)
    check("full sparse range", batch.visible_instance_count == 3)
    for i in range(3):
        check("initial opacity zero " + str(i), alpha_is(batch, i, 0.0))
    var a := pool.acquire()
    var b := pool.acquire()
    var c := pool.acquire()
    var a_slot := pool.slot_for(a)
    var b_slot := pool.slot_for(b)
    var c_slot := pool.slot_for(c)
    var pose_a := Transform3D(Basis.IDENTITY, Vector3(1, 0, 0))
    var pose_b := Transform3D(Basis.IDENTITY, Vector3(2, 0, 0))
    var pose_c := Transform3D(Basis.IDENTITY, Vector3(3, 0, 0))
    check("publish A", adapter.publish(a, pose_a, 0.25))
    check("publish B", adapter.publish(b, pose_b, 0.5))
    check("publish C", adapter.publish(c, pose_c, 1.0))
    check("A alpha", alpha_is(batch, a_slot, 0.25))
    check("B alpha", alpha_is(batch, b_slot, 0.5))
    check("C alpha", alpha_is(batch, c_slot, 1.0))
    check("retire B", adapter.retire(b))
    check("B hidden", alpha_is(batch, b_slot, 0.0))
    check("A unchanged", alpha_is(batch, a_slot, 0.25))
    check("C unchanged and range retained", alpha_is(batch, c_slot, 1.0) and batch.visible_instance_count == 3)
    var d := pool.acquire()
    var pose_d := Transform3D(Basis.IDENTITY, Vector3(4, 1, 0))
    check("reuse B slot", d != b and pool.slot_for(d) == b_slot)
    check("publish D", adapter.publish(d, pose_d, 1.0))
    check("stale publish rejected", not adapter.publish(b, pose_b, 0.0))
    check("stale retirement rejected", not adapter.retire(b))
    check("D unaffected", alpha_is(batch, b_slot, 1.0) and batch.get_instance_transform(b_slot).is_equal_approx(pose_d))
    check("invalid opacity rejected", not adapter.publish(d, pose_d, NAN))
    check("invalid opacity hidden", alpha_is(batch, b_slot, 0.0))
    check("retire invalid D", adapter.retire(d))
    var invalid_pose := Transform3D(Basis.IDENTITY, Vector3(INF, 0, 0))
    check("invalid pose rejected", not adapter.publish(c, invalid_pose, 1.0))
    check("invalid pose hidden", alpha_is(batch, c_slot, 0.0))
    adapter.clear()
    check("pool empty", pool.active_count() == 0)
    for i in range(3):
        check("cleared opacity " + str(i), alpha_is(batch, i, 0.0))
    check("old A invalid", not adapter.retire(a))
    var fresh := pool.acquire()
    check("new monotonic lease", fresh > d)
    check("reacquired publication", adapter.publish(fresh, pose_a, 1.0))
    check("new alpha", alpha_is(batch, pool.slot_for(fresh), 1.0))
    adapter.clear()
    if failures == 0:
        print("Blossom render adapter resource checks passed (not visual acceptance)")
    quit(0 if failures == 0 else 1)
