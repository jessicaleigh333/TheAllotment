extends SceneTree
## Proposed headless fixture for #61 comment 7793542596; not executed.
const Admission := preload("res://assets/garden_art/procedural_blossom_water_admission.gd")
const Budget := preload("res://assets/garden_art/procedural_blossom_water_budget.gd")
var failures: int = 0

func _initialize() -> void:
    call_deferred("verify")

func check(label: String, condition: bool) -> void:
    if not condition:
        failures += 1
        push_error(label)

func verify() -> void:
    var a := Admission.new()
    var b := Budget.new()
    var reserve := Callable(b, "reserve")
    var input := [4, 1, 3, 2]
    b.begin_frame(10, 38)
    check("first pair", a.select(10, input, reserve) == [1, 2])
    check("unchanged input", input == [4, 1, 3, 2])
    check("no duplicate frame", a.select(10, input, reserve).is_empty())
    b.begin_frame(11, 38)
    check("second pair", a.select(11, input, reserve) == [3, 4])
    b.begin_frame(12, 38)
    check("wrap", a.select(12, input, reserve) == [1, 2])
    b.begin_frame(13, 0)
    check("zero budget", a.select(13, input, reserve).is_empty())
    b.begin_frame(14, 19)
    check("removed cursor", a.select(14, [5, 1, 3, 4], reserve) == [3])
    b.begin_frame(15, 57)
    check("older frame denied", a.select(14, input, reserve).is_empty() and b.remaining() == 57)
    check("unique tokens", a.select(15, [3, 3, 1], reserve) == [1, 3] and b.remaining() == 19)
    b.begin_frame(16, 19)
    check("invalid token", a.select(16, [0, 3], reserve).is_empty() and b.remaining() == 19)
    check("invalid token type", a.select(16, [1.0], reserve).is_empty() and b.remaining() == 19)
    check("invalid cost", a.select(16, [1], reserve, 0).is_empty() and b.remaining() == 19)
    check("invalid callable", a.select(16, [1], Callable()).is_empty() and b.remaining() == 19)
    var excessive: Array = []
    excessive.resize(4097)
    excessive.fill(1)
    check("oversized snapshot", a.select(16, excessive, reserve).is_empty() and b.remaining() == 19)
    check("valid retry after invalid input", a.select(16, [5, 4], reserve) == [4])
    a = Admission.new()
    b = Budget.new()
    reserve = Callable(b, "reserve")
    var tokens: Array = []
    for i in range(1, 257):
        tokens.append(i)
    var seen: Dictionary = {}
    for frame in range(20):
        check("begin funded frame", b.begin_frame(frame, 256))
        var grants: Array[int] = a.select(frame, tokens, reserve)
        check("fixed-cost budget", grants.size() == 13 and b.remaining() == 9)
        for token in grants:
            seen[token] = true
        check("same-frame no double reservation", a.select(frame, tokens, reserve).is_empty() and b.remaining() == 9)
    check("all 256 offered admission", seen.size() == 256)
    if failures == 0:
        print("Blossom water admission candidate checks passed")
    quit(0 if failures == 0 else 1)
