extends RefCounted
## Issue #61 comment 7813808145. Untested standalone visual candidate.
# Branch-local cubic pedicel path and terminal flower pose.
# Flower +Z faces outward; cup bottom is (0,0,-cup_depth).
# Control points and distances in meters; roll_hint is a branch-local direction.
static func build(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, cup_depth: float, roll_hint: Vector3, segments: int) -> Dictionary:
	if segments < 2 or segments > 128 or not is_finite(cup_depth) or cup_depth < 0.0 or cup_depth > 1.0:
		return {}
	for p in [p0,p1,p2,p3]:
		if not p.is_finite() or p.length() > 100.0:
			return {}
	if not roll_hint.is_finite() or roll_hint.length() < 0.000001 or roll_hint.length() > 100.0:
		return {}
	var chord := p3 - p0
	if chord.length() < 0.000001:
		return {}
	var forward := chord.normalized()
	# Restrict to forward-progressing cubics; avoids cusp/reversal and zero tangent.
	for edge in [p1-p0,p2-p1,p3-p2]:
		if edge.dot(forward) < 0.000001:
			return {}
	var z := (p3-p2).normalized()
	var hint := roll_hint.normalized()
	var x := hint - z * hint.dot(z)
	# Require a nonparallel authored roll reference; do not silently flip orientation.
	if x.length_squared() < 0.000001:
		return {}
	x = x.normalized()
	var y := z.cross(x).normalized()
	x = y.cross(z).normalized()
	var b := Basis(x,y,z)
	var points := PackedVector3Array()
	points.append(p0)
	for i in range(1,segments):
		var p := p0.bezier_interpolate(p1,p2,p3,float(i)/segments)
		if not p.is_finite() or p.distance_to(points[-1]) < 0.00000001:
			return {}
		points.append(p)
	if p3.distance_to(points[-1]) < 0.00000001:
		return {}
	points.append(p3)
	# The cup base meets the terminal stem point, not the lip.
	var pose := Transform3D(b,p3 + z * cup_depth)
	return {"centerline":points,"flower_pose":pose}
