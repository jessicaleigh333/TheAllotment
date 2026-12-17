extends SceneTree
## Proposed headless fixture for #61 comment 7790031907; not executed.
const Drift := preload("res://assets/garden_art/procedural_blossom_water_drift.gd")
var failures := 0

func _initialize() -> void:
    call_deferred("verify")

func check(label: String, condition: bool) -> void:
    if not condition:
        failures += 1
        push_error(label)

func still(xz: Vector2, id: String) -> Dictionary:
    return {"id": id, "height": 2.0, "flow": Vector2.ZERO}

func current(xz: Vector2, id: String) -> Dictionary:
    return {"id": id, "height": 2.0 + xz.x, "flow": Vector2(0.2, 0.0)}

func bank(xz: Vector2, id: String) -> Dictionary:
    if xz.x > 0.001:
        return {}
    return current(xz, id)

func wrong_id(xz: Vector2, id: String) -> Dictionary:
    var s := current(xz, id)
    if xz.x > 0.001:
        s["id"] = "other"
    return s

func invalid_flow(xz: Vector2, id: String) -> Dictionary:
    return {"id": id, "height": 2.0, "flow": Vector2(INF, 0.0)}

func run_steps(count: int, dt: float) -> Dictionary:
    var pos := Vector3(0.0, 2.005, 0.0)
    var vel := Vector2.ZERO
    var r: Dictionary = {}
    for i in range(count):
        r = Drift.step(pos, vel, "pond", Vector2.ZERO, dt, current)
        if r.get("status") != "floating":
            return r
        pos = r["position"]
        vel = r["velocity_xz"]
    return r

func verify() -> void:
    var p := Vector3(0.0, 2.005, 0.0)
    var r := Drift.step(p, Vector2.ZERO, "pond", Vector2.ZERO, 0.1, still)
    check("still position", r.get("status") == "floating" and p.is_equal_approx(r.get("position", Vector3.INF)))
    r = Drift.step(p, Vector2.ZERO, "pond", Vector2.ZERO, 0.1, current)
    var pos: Vector3 = r.get("position", Vector3.INF)
    var vel: Vector2 = r.get("velocity_xz", Vector2.INF)
    check("constant flow", r.get("status") == "floating" and absf(vel.x - 0.03625385) < 0.00001 and absf(pos.x - 0.00187308) < 0.00001)
    check("destination height", absf(pos.y - (2.005 + pos.x)) < 0.00001)
    var a := run_steps(10, 0.1)
    var b := run_steps(20, 0.05)
    var pa: Vector3 = a.get("position", Vector3.INF)
    var pb: Vector3 = b.get("position", Vector3.INF)
    var va: Vector2 = a.get("velocity_xz", Vector2.INF)
    var vb: Vector2 = b.get("velocity_xz", Vector2.INF)
    check("constant-field partition parity", a.get("status") == "floating" and b.get("status") == "floating" and pa.distance_to(pb) < 0.00001 and va.distance_to(vb) < 0.00001)
    check("dry destination", Drift.step(p, Vector2.ZERO, "pond", Vector2.ZERO, 0.1, bank).get("status") == "recycle")
    check("different surface", Drift.step(p, Vector2.ZERO, "pond", Vector2.ZERO, 0.1, wrong_id).get("status") == "recycle")
    check("nonfinite flow", Drift.step(p, Vector2.ZERO, "pond", Vector2.ZERO, 0.1, invalid_flow).get("status") == "recycle")
    check("negative delta", Drift.step(p, Vector2.ZERO, "pond", Vector2.ZERO, -0.1, still).get("status") == "invalid")
    check("large delta", Drift.step(p, Vector2.ZERO, "pond", Vector2.ZERO, 0.11, still).get("status") == "substep_required")
    check("negative clearance", Drift.step(p, Vector2.ZERO, "pond", Vector2.ZERO, 0.1, still, -0.1).get("status") == "invalid")
    r = Drift.step(p, Vector2(10.0, 0.0), "pond", Vector2(100.0, 0.0), 0.1, current)
    vel = r.get("velocity_xz", Vector2.INF)
    check("bounded velocity", r.get("status") == "floating" and vel.length() <= 1.00001)
    r = Drift.step(p, Vector2(0.2, 0.0), "pond", Vector2.ZERO, 0.0, still)
    check("zero delta", r.get("status") == "floating" and p.is_equal_approx(r.get("position", Vector3.INF)) and Vector2(0.2, 0.0).is_equal_approx(r.get("velocity_xz", Vector2.INF)))
    if failures == 0:
        print("Blossom water drift candidate checks passed")
    quit(0 if failures == 0 else 1)
