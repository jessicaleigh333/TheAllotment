extends RefCounted
# Decorative release velocity only. Inputs are already wind-deformed
# WORLD positions of the same persistent flower, at adjacent visual samples.
# A discontinuity (LOD/prune/reload/teleport) must set same_continuity=false.
static func inherited_velocity(previous_world: Vector3, current_world: Vector3, dt: float, same_continuity: bool, max_gap: float = 0.2, max_jump: float = 0.5, max_speed: float = 2.0) -> Vector3:
	if not same_continuity or not previous_world.is_finite() or not current_world.is_finite():
		return Vector3.ZERO
	if not is_finite(dt) or not is_finite(max_gap) or not is_finite(max_jump) or not is_finite(max_speed):
		return Vector3.ZERO
	if dt <= 0.00001 or max_gap <= 0.0 or dt > max_gap or max_jump <= 0.0 or max_speed <= 0.0:
		return Vector3.ZERO
	var offset := current_world - previous_world
	var distance := offset.length()
	if not is_finite(distance) or distance > max_jump or distance == 0.0:
		return Vector3.ZERO
	var speed := minf(distance / dt, max_speed)
	return offset.normalized() * speed
