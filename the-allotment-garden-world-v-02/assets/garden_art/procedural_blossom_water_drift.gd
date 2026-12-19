extends RefCounted
## Visual-only floating petal drift, issue #61 comment 7790031907.
## Standalone untested candidate; no live water-provider integration.

# sample_water(world_xz: Vector2, surface_id: String) -> Dictionary
# An approved provider returns {"id": surface_id, "height": float,
# "flow": Vector2} for a wet point on that same surface; {} for dry/unknown.
# Flow and wind are horizontal WORLD-space m/s, height is world Y.
static func _valid_sample(s: Dictionary, id: String) -> bool:
    if id.is_empty() or s.get("id", "") != id:
        return false
    var h: Variant = s.get("height")
    var f: Variant = s.get("flow")
    if not (h is float or h is int) or not f is Vector2:
        return false
    return is_finite(float(h)) and f.is_finite()

static func step(
    position: Vector3, velocity_xz: Vector2, surface_id: String,
    wind_xz: Vector2, delta: float, sample_water: Callable,
    clearance_m: float = 0.005, response_s: float = 0.5,
    wind_fraction: float = 0.05, max_speed: float = 1.0
) -> Dictionary:
    if not position.is_finite() or not velocity_xz.is_finite() or not wind_xz.is_finite():
        return {"status": "invalid"}
    if not sample_water.is_valid() or not is_finite(delta) or delta < 0.0:
        return {"status": "invalid"}
    if not is_finite(clearance_m) or clearance_m < 0.0:
        return {"status": "invalid"}
    if not is_finite(response_s) or response_s < 0.001:
        return {"status": "invalid"}
    if not is_finite(wind_fraction) or wind_fraction < 0.0 or wind_fraction > 1.0:
        return {"status": "invalid"}
    if not is_finite(max_speed) or max_speed <= 0.0:
        return {"status": "invalid"}
    # Caller subdivides large visual ticks; no unbounded catch-up on reopening.
    if delta > 0.1:
        return {"status": "substep_required"}
    var xz := Vector2(position.x, position.z)
    var raw: Variant = sample_water.call(xz, surface_id)
    if not raw is Dictionary or not _valid_sample(raw, surface_id):
        return {"status": "recycle"}
    var start: Dictionary = raw
    var flow: Vector2 = start["flow"]
    var target := flow + wind_xz * wind_fraction
    if not target.is_finite() or not is_finite(target.length_squared()):
        return {"status": "invalid"}
    target = target.limit_length(max_speed)
    if not is_finite(velocity_xz.length_squared()):
        return {"status": "invalid"}
    var v0 := velocity_xz.limit_length(max_speed)
    # Exact integration for constant target over this substep.
    var a := 1.0 - exp(-delta / response_s)
    var v1 := v0.lerp(target, a)
    var next_xz := xz + target * delta + (v0 - target) * (response_s * a)
    if not next_xz.is_finite() or not v1.is_finite():
        return {"status": "invalid"}
    raw = sample_water.call(next_xz, surface_id)
    if not raw is Dictionary or not _valid_sample(raw, surface_id):
        return {"status": "recycle"}
    var finish: Dictionary = raw
    var next_position := Vector3(next_xz.x, float(finish["height"]) + clearance_m, next_xz.y)
    if not next_position.is_finite():
        return {"status": "invalid"}
    return {"status": "floating", "position": next_position, "velocity_xz": v1}
