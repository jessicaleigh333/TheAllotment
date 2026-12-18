extends SceneTree
## Proposed unexecuted regression fixture; issue #61 comment 7832977297.
const helper := preload("res://assets/garden_art/procedural_organ_hair_audit_windows.gd")
var failures := 0

func _initialize() -> void:
    call_deferred("verify")

func check(condition: bool, label: String) -> void:
    if not condition:
        failures += 1
        push_error(label)

func verify() -> void:
    # helper is the script above. Synthetic counts; no botanical measurements.
    var p := helper.plan(4096, 489)
    check(p.ok and p.windows.size() == 2, "fixture line 3")
    check(p.windows[0].end == 4089 and p.windows[1].begin == 4089, "fixture line 4")
    check(p.required == 2002944, "fixture line 5")
    check(helper.plan(4096, 488).windows.size() == 1, "fixture line 6")
    check(helper.plan(4096, 4096).windows.size() == 9, "fixture line 7")
    check(not helper.plan(0, 489).ok, "fixture line 8")
    check(not helper.plan(4097, 489).ok, "fixture line 9")
    var receipts: Array[Dictionary] = []
    for w in p.windows:
        var r: Dictionary = w.duplicate()
        r["ok"] = true
        r["checked"] = w.required
        receipts.append(r)
    check(helper.verify(4096, 489, receipts).ok, "fixture line 16")
    receipts[1].begin -= 1
    check(not helper.verify(4096, 489, receipts).ok, "fixture line 18")
    receipts[1].begin += 1
    receipts[1].checked -= 1
    check(not helper.verify(4096, 489, receipts).ok, "fixture line 21")
    receipts[1].checked += 1
    receipts[1].ok = false
    check(not helper.verify(4096, 489, receipts).ok, "fixture line 24")
    receipts[1].ok = true
    receipts.reverse()
    check(not helper.verify(4096, 489, receipts).ok, "fixture line 27")
    receipts.reverse()
    receipts.pop_back()
    check(not helper.verify(4096, 489, receipts).ok, "missing receipt")
    check(not helper.plan(1, 0).ok, "zero vertices")
    check(helper.plan(4000, 500).required == 2000000, "exact budget")
    print("Audit window fixture failures: ", failures)
    quit(0 if failures == 0 else 1)
