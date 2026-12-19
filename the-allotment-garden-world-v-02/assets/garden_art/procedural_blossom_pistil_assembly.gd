extends RefCounted
## Issue #61 comment 7808411499. Untested visual-only candidate.
# Flower XY, +Z outward. Source sphere diameter 1, centered.
# Source cylinder radius .5, height 1, centered on Y.
# Ellipsoid sizes are full diameters in source XYZ; source Y maps to flower +Z.
static func build(ovary_size: Vector3, style_length: float, style_diameter: float, stigma_size: Vector3) -> Dictionary:
	for v in [ovary_size.x, ovary_size.y, ovary_size.z, style_length, style_diameter, stigma_size.x, stigma_size.y, stigma_size.z]:
		if not is_finite(v) or v < 0.000001 or v > 1.0:
			return {}
	# Positive-handed orthogonal frame: X cross Z = -Y.
	var x := Vector3.RIGHT
	var y := Vector3.BACK
	var z := Vector3.DOWN
	var join := y * ovary_size.y
	var tip := join + y * style_length
	var ovary := Transform3D(Basis(x * ovary_size.x, y * ovary_size.y, z * ovary_size.z), join * 0.5)
	var style := Transform3D(Basis(x * style_diameter, y * style_length, z * style_diameter), (join + tip) * 0.5)
	var stigma := Transform3D(Basis(x * stigma_size.x, y * stigma_size.y, z * stigma_size.z), tip + y * stigma_size.y * 0.5)
	return {"ovary": ovary, "style": style, "stigma": stigma}
