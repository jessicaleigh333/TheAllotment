extends RefCounted
## Issue #61 comment 7832977297. Standalone candidate; unexecuted.
# Offline planner for ONE shared mesh and an independently ordered slot manifest.
# All windows are half-open [begin,end); never omit cross-window clearance pairs.
const MAX_SLOTS := 4096
const MAX_VERTICES := 4096
const MAX_CHECKS := 2000000

static func plan(slot_count: int, stored_vertices: int) -> Dictionary:
    if slot_count < 1 or slot_count > MAX_SLOTS or stored_vertices < 1 or stored_vertices > MAX_VERTICES:
        return {"ok": false, "reason": "manifest_or_vertex_count"}
    @warning_ignore("integer_division")
    var capacity: int = MAX_CHECKS / stored_vertices
    var windows: Array[Dictionary] = []
    var begin := 0
    while begin < slot_count:
        var end := mini(slot_count, begin + capacity)
        windows.append({"begin": begin, "end": end,
            "required": (end - begin) * stored_vertices})
        begin = end
    return {"ok": true, "windows": windows, "required": slot_count * stored_vertices}

# Each receipt must come from the actual capsule audit on the exact frozen slice.
# receipts carry begin/end, ok, checked, required; adapter attaches slice indices.
# Validate in planned order, not just by total checks.
static func verify(slot_count: int, stored_vertices: int,
        receipts: Array[Dictionary]) -> Dictionary:
    var expected := plan(slot_count, stored_vertices)
    if not expected.ok:
        return expected
    var windows: Array = expected.windows
    if receipts.size() != windows.size():
        return {"ok": false, "reason": "receipt_count"}
    var checked := 0
    for i in range(windows.size()):
        var w: Dictionary = windows[i]
        var r := receipts[i]
        if typeof(r.get("ok")) != TYPE_BOOL or not r["ok"]:
            return {"ok": false, "reason": "audit_failed", "window": i}
        for key in ["begin", "end", "required", "checked"]:
            if typeof(r.get(key)) != TYPE_INT:
                return {"ok": false, "reason": "receipt_type", "window": i, "field": key}
        if r.begin != w.begin or r.end != w.end or r.required != w.required or r.checked != w.required:
            return {"ok": false, "reason": "coverage_mismatch", "window": i}
        checked += int(r.checked)
    return {"ok": true, "checked": checked, "required": expected.required}
