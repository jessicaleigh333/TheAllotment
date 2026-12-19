extends RefCounted
## Issue #61 comment 7803767092; unexecuted candidate, not a cultivar profile.
const Validator := preload("res://assets/garden_art/procedural_mesh_validator.gd")
# Original modeled petal, not a measured cultivar outline.
# XY blade, +Z front, origin at nominal tumble center.
static func build(length_m: float, width_m: float, cup_m: float, notch_fraction: float) -> Dictionary:
	if not is_finite(length_m) or not is_finite(width_m) or not is_finite(cup_m) or not is_finite(notch_fraction):
		return {}
	if length_m < 0.00001 or width_m < 0.00001 or length_m > 10.0 or width_m > 10.0:
		return {}
	if cup_m < 0.0 or cup_m > length_m or notch_fraction < 0.0 or notch_fraction > 0.2:
		return {}
	var outline := PackedVector2Array([
		Vector2(0, 0), Vector2(-0.30, 0.20), Vector2(-0.50, 0.65),
		Vector2(-0.35, 0.95), Vector2(-0.14, 1.0), Vector2(0, 1.0 - notch_fraction),
		Vector2(0.14, 1.0), Vector2(0.35, 0.95), Vector2(0.50, 0.65),
		Vector2(0.30, 0.20)])
	var vertices := PackedVector3Array([Vector3.ZERO])
	var uv := PackedVector2Array([Vector2(0.5, 0.47)])
	for p in outline:
		var z := cup_m * 4.0 * p.x * p.x
		vertices.append(Vector3(p.x * width_m, (p.y - 0.53) * length_m, z))
		uv.append(Vector2(p.x + 0.5, 1.0 - p.y))
	var indices := PackedInt32Array()
	var normals := PackedVector3Array()
	normals.resize(vertices.size())
	for i in range(outline.size()):
		var a := i + 1
		var b := (i + 1) % outline.size() + 1
		# Clockwise viewed from +Z; reversed cross for front normal.
		var n := (vertices[b] - vertices[0]).cross(vertices[a] - vertices[0])
		if not n.is_finite() or n.length_squared() == 0.0:
			return {}
		indices.append_array(PackedInt32Array([0, a, b]))
		normals[0] += n
		normals[a] += n
		normals[b] += n
	for i in range(normals.size()):
		normals[i] = normals[i].normalized()
		if not normals[i].is_finite() or normals[i].z <= 0.0:
			return {}
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = indices
	if not Validator.validate_surface(arrays, 10.0).is_empty():
		return {}
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	if not Validator.validate(mesh, 10.0).is_empty():
		return {}
	return {"mesh": mesh, "attachment_local": vertices[1]}
