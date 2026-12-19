extends SceneTree
## Untested fixture for issue #61 comment 7798031221.
const Space := preload("res://assets/garden_art/procedural_blossom_pose_space.gd")
var failures := 0

func _initialize() -> void:
    call_deferred("verify")

func check(label: String, ok: bool) -> void:
    if not ok:
        failures += 1
        push_error(label)

func round_trip(parent: Transform3D, world: Transform3D) -> void:
    var s := Space.prepare(parent)
    check("valid parent", s.get("ok", false))
    if not s.get("ok", false):
        return
    var r := Space.local_pose(s, world)
    check("valid local pose", r.get("ok", false))
    if r.get("ok", false):
        var local: Transform3D = r["pose"]
        check("full affine round trip", (parent * local).is_equal_approx(world))

func verify() -> void:
    var world := Transform3D(Basis(Vector3.UP, 0.4), Vector3(12, 8, 1))
    var parent := Transform3D(Basis.IDENTITY.scaled(Vector3(2, 4, 0.5)), Vector3(10, 0, 0))
    round_trip(Transform3D.IDENTITY, world)
    round_trip(parent, world)
    var result := Space.local_pose(Space.prepare(parent), world)
    check("expected local origin", result.get("ok", false))
    if result.get("ok", false):
        var pose: Transform3D = result["pose"]
        check("local origin", pose.origin.is_equal_approx(Vector3(1, 2, 2)))
    round_trip(Transform3D(Basis.IDENTITY.scaled(Vector3(-1, 2, 1)), Vector3.ONE), world)
    round_trip(Transform3D(Basis(Vector3(1, 0, 0), Vector3(0.5, 1, 0), Vector3.BACK), Vector3.ZERO), world)
    round_trip(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.01), Vector3.ZERO), world)
    check("singular", not Space.prepare(Transform3D(Basis.IDENTITY.scaled(Vector3(1, 0, 1)), Vector3.ZERO)).get("ok", false))
    check("ill conditioned", not Space.prepare(Transform3D(Basis.IDENTITY.scaled(Vector3(1, 1, 0.0000001)), Vector3.ZERO)).get("ok", false))
    check("nonfinite pose", not Space.local_pose(Space.prepare(parent), Transform3D(Basis.IDENTITY, Vector3(INF, 0, 0))).get("ok", false))
    check("rejected snapshot", not Space.local_pose({"ok": false}, world).get("ok", false))
    check("invalid limit", not Space.prepare(parent, 2.0).get("ok", false))
    if failures == 0:
        print("Blossom pose-space candidate checks passed")
    quit(0 if failures == 0 else 1)
