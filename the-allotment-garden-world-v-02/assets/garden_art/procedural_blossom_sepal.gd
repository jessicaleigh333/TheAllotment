extends RefCounted
## Issue #61 comment 7812026690. Standalone visual-only candidate; untested.
const Validator := preload("res://assets/garden_art/procedural_mesh_validator.gd")
# One reusable sepal: +Y from base to tip; +Z faces away from cup.
# All dimensions are authored visual parameters in meters.
static func build(length_m: float, base_half: float, bulge_half: float, tooth_depth: float, teeth: int, bend: float) -> ArrayMesh:
	for v in [length_m, base_half, bulge_half]:
		if not is_finite(v) or v < 0.000001 or v > 1.0:
			return null
	if not is_finite(tooth_depth) or tooth_depth < 0.0 or tooth_depth > bulge_half:
		return null
	if teeth < 0 or teeth > 32 or not is_finite(bend) or absf(bend) > length_m:
		return null
	var steps := 8 if teeth == 0 else 4 * teeth
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(steps):
		var t := float(i) / steps
		var taper := sin(PI * t)
		var half := base_half * (1.0 - t) + bulge_half * taper
		var left := half
		var right := half
		if teeth > 0:
			if i % 4 == 1:
				right += tooth_depth * taper
			elif i % 4 == 3:
				left += tooth_depth * taper
		for j in range(3):
			var x := -left if j == 0 else (right if j == 2 else 0.0)
			st.set_uv(Vector2(float(j) * 0.5, t))
			st.add_vertex(Vector3(x, length_m * t, bend * t * t))
	var tip := 3 * steps
	st.set_uv(Vector2(0.5, 1.0))
	st.add_vertex(Vector3(0.0, length_m, bend))
	for i in range(steps - 1):
		for j in range(2):
			var a := 3 * i + j
			for index in [a, a+3, a+1, a+1, a+3, a+4]:
				st.add_index(index)
	for j in range(2):
		var a := 3 * (steps - 1) + j
		for index in [a, tip, a+1]:
			st.add_index(index)
	st.generate_normals()
	var arrays := st.commit_to_arrays()
	if not Validator.validate_surface(arrays, 4.0).is_empty():
		return null
	for normal in arrays[Mesh.ARRAY_NORMAL]:
		if not normal.is_finite() or normal.z <= 0.0 or absf(normal.length() - 1.0) > 0.001:
			return null
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	if not Validator.validate(mesh, 4.0).is_empty():
		return null
	return mesh

# Flower-local cup lip at z=0; +Z outward along flower axis.
# flare=0 hangs toward -Z; flare=PI/2 spreads radially.
static func ring_poses(count: int, lip_r: float, flare: float, phase: float, z_offset: float) -> Array[Transform3D]:
	var result: Array[Transform3D] = []
	if count < 1 or count > 64 or not is_finite(lip_r) or lip_r <= 0.0 or lip_r > 1.0:
		return result
	if not is_finite(flare) or flare < 0.0 or flare > PI or not is_finite(phase) or not is_finite(z_offset) or absf(z_offset) > 1.0:
		return result
	for i in range(count):
		var angle := fposmod(phase, TAU) + TAU * float(i) / count
		var radial := Vector3(cos(angle), sin(angle), 0.0)
		var x := radial.cross(Vector3.BACK)
		var y := radial * sin(flare) - Vector3.BACK * cos(flare)
		var z := x.cross(y)
		result.append(Transform3D(Basis(x,y,z), radial * lip_r + Vector3.BACK * z_offset))
	return result
