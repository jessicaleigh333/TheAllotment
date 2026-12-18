extends SceneTree
## Proposed, unexecuted regression fixture; issue #61 comment 7834374528.
const helper := preload("res://assets/garden_art/procedural_organ_hair_snapshot_binding.gd")
var failures := 0

func _initialize() -> void:
    call_deferred("verify")

func check(condition: bool, label: String) -> void:
    if not condition:
        failures += 1
        push_error(label)

func verify() -> void:
    # Proposed test (helper is the script above; not executed).
    var mesh_hash := "a".repeat(64)
    var slots := [
        ["hair_a", Transform3D.IDENTITY, Vector3.ZERO, Vector3.UP * 0.0002, 0.000006],
        ["hair_b", Transform3D.IDENTITY, Vector3.RIGHT * 0.001, Vector3(0.001, 0.0002, 0.0), 0.000006]
    ]
    var s := helper.snapshot("cup", mesh_hash, "radius-v1", 1e-7, slots)
    check(s.ok, "fixture 8")
    var receipt := {"snapshot_digest": s.digest, "window_digest": helper.window_digest(s, 0, 1)}
    check(helper.matches(s, 0, 1, receipt), "fixture 10")
    check(not helper.matches(s, 1, 2, receipt), "fixture 11")
    slots.reverse()
    var reordered := helper.snapshot("cup", mesh_hash, "radius-v1", 1e-7, slots)
    check(not helper.matches(reordered, 0, 1, receipt), "fixture 14")
    slots.reverse()
    slots[1][4] = 0.000007
    var changed := helper.snapshot("cup", mesh_hash, "radius-v1", 1e-7, slots)
    check(not helper.matches(changed, 0, 1, receipt), "fixture 18") # even outside this slice
    check(not helper.matches(helper.snapshot("cup", "b".repeat(64), "radius-v1", 1e-7, slots), 0, 1, receipt), "fixture 19")
    slots[1][0] = "hair_a"
    check(not helper.snapshot("cup", mesh_hash, "radius-v1", 1e-7, slots).ok, "fixture 21")
    slots[1][0] = "hair_b"
    slots[1][4] = 0.000006
    check(not helper.matches(helper.snapshot("cup", "b".repeat(64), "radius-v1", 1e-7, slots), 0, 1, receipt), "mesh-only change")
    check(not helper.matches(helper.snapshot("cup", mesh_hash, "radius-v2", 1e-7, slots), 0, 1, receipt), "policy-only change")
    check(not helper.matches(helper.snapshot("cup", mesh_hash, "radius-v1", 2e-7, slots), 0, 1, receipt), "margin-only change")
    check(not helper.matches(helper.snapshot("pedicel", mesh_hash, "radius-v1", 1e-7, slots), 0, 1, receipt), "group-only change")
    check(not helper.matches(s, 0, 1, {}), "missing receipt")
    check(helper.window_digest(s, 1, 1).is_empty(), "empty window")
    slots[1][4] = NAN
    check(not helper.snapshot("cup", mesh_hash, "radius-v1", 1e-7, slots).ok, "nonfinite radius")
    print("Snapshot binding fixture failures: ", failures)
    quit(0 if failures == 0 else 1)
