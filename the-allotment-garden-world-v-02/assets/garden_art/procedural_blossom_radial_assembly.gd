extends RefCounted
## Issue #61 comment 7805360272. Untested standalone visual-only candidate.
# Flower frame: XY plane, +Z outward. Petal mesh +Y points base to tip.
# Returns flower-local poses in stable slot order; no scene or simulation writes.
static func build(count: int, radius_m: float, phase: float, lift: float, attachment_local: Vector3) -> Array[Transform3D]:
	var poses: Array[Transform3D] = []
	if count < 1 or count > 64 or not is_finite(radius_m) or radius_m < 0.0 or radius_m > 10.0:
		return poses
	if not is_finite(phase) or not is_finite(lift) or absf(lift) > PI * 0.5 or not attachment_local.is_finite():
		return poses
	if attachment_local.length() > 10.0:
		return poses
	var start := fposmod(phase, TAU)
	for slot in range(count):
		var angle := start + TAU * float(slot) / float(count)
		var radial := Vector3(cos(angle), sin(angle), 0.0)
		var x_axis := radial.cross(Vector3.BACK)
		var y_axis := radial * cos(lift) + Vector3.BACK * sin(lift)
		var z_axis := x_axis.cross(y_axis)
		var b := Basis(x_axis, y_axis, z_axis)
		var anchor := radius_m * radial
		poses.append(Transform3D(b, anchor - b * attachment_local))
	return poses
