extends SceneTree
## Proposed headless regression fixture for #61 comment 7791173514; not executed.
const Guard := preload("res://assets/garden_art/procedural_blossom_water_path.gd")
var failures := 0
var points: Array[Vector2] = []

func _initialize() -> void:
    call_deferred("verify")

func check(label: String, condition: bool) -> void:
    if not condition:
        failures += 1
        push_error(label)

func wet(p: Vector2, id: String) -> Dictionary:
    points.append(p)
    return {"id": id, "height": 2.0, "flow": Vector2.ZERO}

func dry_strip(p: Vector2, id: String) -> Dictionary:
    if p.x >= 0.035 and p.x <= 0.065:
        return {}
    return wet(p, id)

func wrong_id(p: Vector2, id: String) -> Dictionary:
    var s := wet(p, id)
    if p.x >= 0.035 and p.x <= 0.065:
        s["id"] = "other"
    return s

func bad_height(p: Vector2, id: String) -> Dictionary:
    var s := wet(p, id)
    s["height"] = INF
    return s

func bad_flow(p: Vector2, id: String) -> Dictionary:
    var s := wet(p, id)
    s["flow"] = Vector2(INF, 0.0)
    return s

func narrow_gap(p: Vector2, id: String) -> Dictionary:
    # Known limitation: sampling cannot certify continuous coverage.
    if p.x >= 0.009 and p.x <= 0.011:
        return {}
    return wet(p, id)

func verify() -> void:
    var a := Vector2.ZERO
    var b := Vector2(0.1, 0.0)
    points.clear()
    check("same water", Guard.check_segment(a, b, "pond", wet) == "sampled_wet")
    check("bounded sample count", points.size() >= 6 and points.size() <= 7)
    if points.size() >= 2:
        check("endpoints", points.front().is_equal_approx(a) and points.back().is_equal_approx(b))
        for i in range(1, points.size()):
            check("sample spacing", points[i].distance_to(points[i - 1]) <= 0.020001)
    check("interior dry strip", Guard.check_segment(a, b, "pond", dry_strip) == "recycle")
    check("reverse dry strip", Guard.check_segment(b, a, "pond", dry_strip) == "recycle")
    check("different ID", Guard.check_segment(a, b, "pond", wrong_id) == "recycle")
    check("nonfinite height", Guard.check_segment(a, b, "pond", bad_height) == "recycle")
    check("nonfinite flow", Guard.check_segment(a, b, "pond", bad_flow) == "recycle")
    points.clear()
    check("budget exhaustion", Guard.check_segment(a, Vector2.RIGHT, "pond", wet) == "budget_exceeded")
    check("no queries on exhaustion", points.is_empty())
    check("zero length wet", Guard.check_segment(a, a, "pond", wet) == "sampled_wet")
    var d := Vector2(0.05, 0.0)
    check("zero length dry", Guard.check_segment(d, d, "pond", dry_strip) == "recycle")
    check("empty ID", Guard.check_segment(a, b, "", wet) == "invalid")
    check("invalid spacing", Guard.check_segment(a, b, "pond", wet, 0.0) == "invalid")
    check("invalid endpoint", Guard.check_segment(Vector2.INF, b, "pond", wet) == "invalid")
    check("invalid interval budget", Guard.check_segment(a, b, "pond", wet, 0.02, 65) == "invalid")
    check("documented narrow-gap counterexample", Guard.check_segment(a, Vector2(0.08, 0.0), "pond", narrow_gap) == "sampled_wet")
    if failures == 0:
        print("Blossom water path candidate checks passed (sampling only)")
    quit(0 if failures == 0 else 1)
