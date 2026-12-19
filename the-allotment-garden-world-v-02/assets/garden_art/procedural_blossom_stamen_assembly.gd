extends RefCounted
## Issue #61 comment 7806908443. Untested visual-only candidate.
# Flower XY, +Z outward. Unit source cylinder: radius 0.5, height 1, centered on Y.
# Unit source sphere: diameter 1, centered at origin. No species defaults.
static func build(count: int, ring: float, height: float, lean: float, filament_diameter: float, anther_size: Vector3, phase: float) -> Dictionary:
	if count < 1 or count > 128 or not anther_size.is_finite():
		return {}
	for v in [ring, height, lean, filament_diameter, phase]:
		if not is_finite(v):
			return {}
	if ring < 0.0 or ring > 1.0 or height < 0.000001 or height > 1.0 or absf(lean) > 1.0 or ring + lean < 0.0:
		return {}
	if filament_diameter < 0.000001 or filament_diameter > 1.0:
		return {}
	for v in [anther_size.x, anther_size.y, anther_size.z]:
		if v < 0.000001 or v > 1.0:
			return {}
	var filaments: Array[Transform3D] = []
	var anthers: Array[Transform3D] = []
	var start := fposmod(phase, TAU)
	for slot in range(count):
		var angle := start + TAU * float(slot) / float(count)
		var radial := Vector3(cos(angle), sin(angle), 0.0)
		var base := radial * ring
		var delta := radial * lean + Vector3.BACK * height
		var axis := delta.normalized()
		var tangent := radial.cross(Vector3.BACK)
		var normal := tangent.cross(axis)
		var filament_basis := Basis(tangent * filament_diameter, delta, normal * filament_diameter)
		var head_basis := Basis(tangent * anther_size.x, axis * anther_size.y, normal * anther_size.z)
		filaments.append(Transform3D(filament_basis, base + delta * 0.5))
		anthers.append(Transform3D(head_basis, base + delta + axis * anther_size.y * 0.5))
	return {"filaments": filaments, "anthers": anthers}
