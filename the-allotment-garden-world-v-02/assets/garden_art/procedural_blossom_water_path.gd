extends RefCounted
## Visual-only path sampling, #61 comment 7791173514. Unexecuted prototype.

# World XZ meters. sample_water(xz, id) -> {"id": id, "height": number,
# "flow": Vector2} for a wet point, or {} for dry/unknown.
# "sampled_wet" is NOT a proof of continuous wet coverage.
static func check_segment(
    start: Vector2, finish: Vector2, surface_id: String,
    sample_water: Callable, spacing_m: float = 0.02,
    max_intervals: int = 16
) -> String:
    if not start.is_finite() or not finish.is_finite():
        return "invalid"
    if surface_id.is_empty() or not sample_water.is_valid():
        return "invalid"
    if not is_finite(spacing_m) or spacing_m <= 0.0:
        return "invalid"
    if max_intervals < 1 or max_intervals > 64:
        return "invalid"
    var distance := start.distance_to(finish)
    if not is_finite(distance):
        return "invalid"
    var ratio := distance / spacing_m
    if not is_finite(ratio) or ratio > float(max_intervals):
        return "budget_exceeded"
    var intervals := maxi(1, ceili(ratio))
    for i in range(intervals + 1):
        var p := start.lerp(finish, float(i) / float(intervals))
        if not p.is_finite():
            return "invalid"
        var raw: Variant = sample_water.call(p, surface_id)
        if not raw is Dictionary:
            return "recycle"
        var s: Dictionary = raw
        if s.get("id", "") != surface_id:
            return "recycle"
        var h: Variant = s.get("height")
        var f: Variant = s.get("flow")
        if not (h is float or h is int) or not f is Vector2:
            return "recycle"
        if not is_finite(float(h)) or not f.is_finite():
            return "recycle"
    return "sampled_wet"
