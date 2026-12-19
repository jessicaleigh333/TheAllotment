extends SceneTree
## Proposed headless regression fixture; not executed.
const Budget := preload("res://assets/garden_art/procedural_blossom_water_budget.gd")
const Drift := preload("res://assets/garden_art/procedural_blossom_water_drift.gd")
const Guard := preload("res://assets/garden_art/procedural_blossom_water_path.gd")
var failures: int = 0
var provider_calls: int = 0

func _initialize() -> void:
    call_deferred("verify")

func check(label: String, condition: bool) -> void:
    if not condition:
        failures += 1
        push_error(label)

func wet(_p: Vector2, id: String) -> Dictionary:
    provider_calls += 1
    return {"id": id, "height": 2.0, "flow": Vector2.ZERO}

func verify() -> void:
    var budget := Budget.new()
    check("no frame", not budget.reserve(0, 1))
    check("begin", budget.begin_frame(10, 5))
    check("reserve two", budget.reserve(10, 2))
    check("remaining three", budget.remaining() == 3)
    check("oversize rejected", not budget.reserve(10, 4))
    check("unchanged after failure", budget.remaining() == 3)
    check("same frame cannot reset", not budget.begin_frame(10, 999))
    check("older frame cannot reset", not budget.begin_frame(9, 999))
    check("future reservation rejected", not budget.reserve(11, 1))
    check("old reservation rejected", not budget.reserve(9, 1))
    check("use remainder", budget.reserve(10, 3))
    check("exhaustion", not budget.reserve(10, 1))
    check("new frame", budget.begin_frame(11, 5))
    check("invalid reservations", not budget.reserve(11, 0) and not budget.reserve(11, -1))
    check("invalid limit", not budget.begin_frame(12, -1) and not budget.begin_frame(12, 65537))
    check("no change", budget.remaining() == 5)
    check("zero limit allowed", budget.begin_frame(12, 0))
    check("zero limit rejects", not budget.reserve(12, 1))

    check("saturated garden frame", budget.begin_frame(13, 256))
    provider_calls = 0
    var published := 0
    var refused := 0
    for i in range(256):
        if not budget.reserve(13, 2):
            refused += 1
            continue
        var p := Vector3(float(i), 2.005, 0.0)
        var candidate: Dictionary = Drift.step(p, Vector2.ZERO, "pond", Vector2.ZERO, 0.1, wet)
        if candidate.get("status") != "floating":
            check("valid drift", false)
            continue
        if not budget.reserve(13, 17):
            refused += 1
            continue
        var next: Vector3 = candidate["position"]
        if Guard.check_segment(Vector2(p.x, p.z), Vector2(next.x, next.z), "pond", wet) == "sampled_wet":
            published += 1
    check("some accepted", published > 0)
    check("some refused", refused > 0)
    check("no unchecked publication", published + refused == 256)
    check("all provider calls covered by reservations", provider_calls <= 256 - budget.remaining())
    check("aggregate limit", provider_calls <= 256)
    check("cannot reset between ticks", not budget.begin_frame(13, 256))
    check("next render frame", budget.begin_frame(14, 256) and budget.remaining() == 256)
    if failures == 0:
        print("Blossom water budget candidate checks passed")
    quit(0 if failures == 0 else 1)
