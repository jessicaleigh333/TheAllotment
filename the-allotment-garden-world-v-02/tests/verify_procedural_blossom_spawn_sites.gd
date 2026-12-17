extends SceneTree
## Proposed regression fixture for issue #61 comment 7800869943; unexecuted.
const Sites := preload("res://assets/garden_art/procedural_blossom_spawn_sites.gd")
var failures := 0

func _initialize() -> void:
    call_deferred("verify")

func check(label: String, condition: bool) -> void:
    if not condition:
        failures += 1
        push_error(label)

func ids(rows: Array[Dictionary]) -> Array[String]:
    var out: Array[String] = []
    for row in rows:
        out.append(row["organ_id"])
    return out

func verify() -> void:
    var a := Sites.new()
    var b := Sites.new()
    var input: Array[String] = ["a","b","c","d"]
    var reverse: Array[String] = ["d","c","a","b"]
    var live := {"a": Vector3.ZERO, "b": Vector3(1,2,3), "c": Vector3.UP, "d": Vector3.RIGHT}
    check("rebuild a", a.rebuild(input, 61))
    check("rebuild b", b.rebuild(reverse, 61))
    var full := ids(a.take(4, live, Transform3D.IDENTITY))
    var split := ids(b.take(2, live, Transform3D.IDENTITY))
    split.append_array(ids(b.take(2, live, Transform3D.IDENTITY)))
    check("input order and split grant invariance", full == split and full.size() == 4)
    for id in input:
        check("unique " + id, full.count(id) == 1)
    check("zero request does not advance", a.take(0, live, Transform3D.IDENTITY).is_empty())
    check("wrap repeats permutation", ids(a.take(4, live, Transform3D.IDENTITY)) == full)
    var single := a.take(4, {"b": Vector3(1,2,3), "a": "invalid", "c": Vector3.INF}, Transform3D(Basis.IDENTITY, Vector3(10,0,-5)))
    check("only current finite anchor", ids(single) == ["b"])
    if single.size() == 1:
        check("world translation", single[0]["world_position"] == Vector3(11,2,-2))
    var transform := Transform3D(Basis(Vector3(0,2,0), Vector3(-3,0,0), Vector3(0,0,0.5)), Vector3(10,0,-5))
    var moved := a.take(4, {"b": Vector3(1,2,3)}, transform)
    check("rotated scaled parent", moved.size() == 1)
    if moved.size() == 1:
        check("world coordinate", moved[0]["world_position"].is_equal_approx(Vector3(4,2,-3.5)))
    check("invalid transform", a.take(4, live, Transform3D(Basis.IDENTITY, Vector3.INF)).is_empty())

    var many: Array[String] = []
    var all_live := {}
    for i in range(64):
        var id := "branch/%s" % i
        many.append(id)
        all_live[id] = Vector3(float(i), 0, 0)
    check("large rebuild", a.rebuild(many, 771))
    var order := ids(a.take(32, all_live, Transform3D.IDENTITY))
    order.append_array(ids(a.take(32, all_live, Transform3D.IDENTITY)))
    check("64 anchor cycle", order.size() == 64)
    var remaining := {}
    for i in range(32, order.size()):
        remaining[order[i]] = all_live[order[i]]
    check("reset large snapshot", a.rebuild(many, 771))
    check("bounded empty scan", a.take(4, remaining, Transform3D.IDENTITY).is_empty())
    check("next call reaches remaining sites", a.take(4, remaining, Transform3D.IDENTITY).size() == 4)

    var duplicate: Array[String] = ["a","a"]
    check("reject duplicate", not a.rebuild(duplicate, 61))
    check("failed rebuild clears", a.take(4, live, Transform3D.IDENTITY).is_empty())
    var blank: Array[String] = [""]
    check("reject empty ID", not a.rebuild(blank, 61))
    var excessive: Array[String] = []
    for i in range(4097):
        excessive.append(str(i))
    check("reject oversized snapshot", not a.rebuild(excessive, 61))
    check("oversized clears", a.take(4, live, Transform3D.IDENTITY).is_empty())
    if failures == 0:
        print("Blossom spawn site candidate checks passed")
    quit(0 if failures == 0 else 1)
