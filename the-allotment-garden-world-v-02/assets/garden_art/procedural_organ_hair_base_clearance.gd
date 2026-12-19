extends RefCounted
## Issue #61 comment 7829705602. Untested visual diagnostic.
# Offline diagnostic: independently frozen root centers and enclosing base radii
# in the same tightly rebased organ-local metric frame.
static func audit(roots: PackedVector3Array, radii_m: PackedFloat32Array,
        clearance_m: float, numeric_margin_m: float = 0.0) -> Dictionary:
    var n := roots.size()
    if n > 4096 or radii_m.size() != n:
        return {"ok": false, "reason": "array_size"}
    if not is_finite(clearance_m) or clearance_m < 0.0 or clearance_m > 0.01:
        return {"ok": false, "reason": "clearance"}
    if not is_finite(numeric_margin_m) or numeric_margin_m < 0.0 or numeric_margin_m > 0.00001:
        return {"ok": false, "reason": "margin"}
    for i in range(n):
        if not roots[i].is_finite() or roots[i].length() > 1.0:
            return {"ok": false, "reason": "root", "slot": i}
        if not is_finite(radii_m[i]) or radii_m[i] < 1e-8 or radii_m[i] > 0.01:
            return {"ok": false, "reason": "radius", "slot": i}
    var examples: Array[Dictionary] = []
    var warnings := 0
    var checked := 0
    for i in range(n):
        for j in range(i + 1, n):
            var threshold := float(radii_m[i]) + float(radii_m[j]) + clearance_m + numeric_margin_m
            var d2 := roots[i].distance_squared_to(roots[j])
            checked += 1
            if d2 <= threshold * threshold:
                warnings += 1
                if examples.size() < 32:
                    examples.append({"a": i, "b": j, "distance_m": sqrt(d2),
                        "threshold_m": threshold})
    return {"ok": true, "clear": warnings == 0, "checked": checked,
        "warning_count": warnings, "examples": examples}
