extends RefCounted
## Visual-only lifetime calculation; issue #61 comment 7787139412.
## Standalone review candidate, not wired into gameplay.

# total_age and settled_age are absolute ages on the SAME capped visual clock.
# settled_age = -1.0 while airborne; otherwise >= 0, captured at first hit.
# All timing settings are artistic, not botanical or decomposition measurements.
# Return x = opacity multiplier, y = 1.0 when the caller MUST recycle this slot.
static func petal_life_sample(total_age: float, settled_age: float,
		max_life: float, rest_hold: float, fade_duration: float) -> Vector2:
	if not is_finite(total_age) or not is_finite(settled_age):
		return Vector2(0.0, 1.0)
	if not is_finite(max_life) or not is_finite(rest_hold) or not is_finite(fade_duration):
		return Vector2(0.0, 1.0)
	if total_age < 0.0 or max_life <= 0.0 or rest_hold < 0.0 or fade_duration < 0.0:
		return Vector2(0.0, 1.0)
	if settled_age != -1.0 and (settled_age < 0.0 or settled_age > total_age + 0.00001):
		return Vector2(0.0, 1.0)
	if total_age >= max_life:
		return Vector2(0.0, 1.0)
	# An airborne petal fades toward its absolute hard deadline.
	var remaining := max_life - total_age
	var alpha := 1.0
	if fade_duration > 0.0:
		var t := clampf(remaining / fade_duration, 0.0, 1.0)
		alpha = t * t * (3.0 - 2.0 * t)
	if settled_age >= 0.0:
		# Avoid adding hold + duration (potential overflow on malformed settings).
		var elapsed_fade := settled_age - rest_hold
		if elapsed_fade >= fade_duration:
			return Vector2(0.0, 1.0)
		if elapsed_fade > 0.0:
			var u := clampf(1.0 - elapsed_fade / fade_duration, 0.0, 1.0)
			alpha = minf(alpha, u * u * (3.0 - 2.0 * u))
	return Vector2(alpha, 0.0)
