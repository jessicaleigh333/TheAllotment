extends RefCounted
## Issue #61 comment 7810128175; standalone untested visual candidate.
const Validator := preload("res://assets/garden_art/procedural_mesh_validator.gd")
# Generic flower-local hollow cup: +Z outward, lip at z=0.
# Dimensions in meters, all supplied by an authored visual profile.
static func build(base_r: float, lip_r: float, depth: float, wall: float, floor_thickness: float, sides: int) -> ArrayMesh:
	for v in [base_r, lip_r, depth, wall, floor_thickness]:
		if not is_finite(v) or v < 0.000001 or v > 1.0:
			return null
	if sides < 8 or sides > 128 or floor_thickness >= depth or wall >= minf(base_r, lip_r):
		return null
	var slope := (lip_r - base_r) / depth
	var floor_r := lerpf(base_r, lip_r, floor_thickness / depth) - wall
	var inner_lip := lip_r - wall
	# Avoid near-collapsed cavities at the engineering precision floor.
	if minf(floor_r, inner_lip) < 0.000001 or depth - floor_thickness < 0.000001:
		return null
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	# Each patch has separate vertices at hard edges; seam endpoints coincide.
	# x=radius, y=axial z. Patch order outer, inner, rim.
	var low := [Vector2(base_r, -depth), Vector2(floor_r, -depth + floor_thickness), Vector2(inner_lip, 0.0)]
	var high := [Vector2(lip_r, 0.0), Vector2(inner_lip, 0.0), Vector2(lip_r, 0.0)]
	var stride := sides + 1
	for patch in range(3):
		var start := vertices.size()
		for row in range(2):
			var section: Vector2 = low[patch] if row == 0 else high[patch]
			for j in range(stride):
				var angle := TAU * float(j % sides) / float(sides)
				var radial := Vector3(cos(angle), sin(angle), 0.0)
				var normal := (radial - Vector3.BACK * slope).normalized()
				if patch == 1:
					normal = -normal
				elif patch == 2:
					normal = Vector3.BACK
				vertices.append(radial * section.x + Vector3.BACK * section.y)
				normals.append(normal)
				uvs.append(Vector2(float(j) / sides, float(row)))
		for j in range(sides):
			var a := start + j
			var b := a + 1
			var c := a + stride
			var d := c + 1
			# Godot clockwise front faces.
			if patch == 0:
				indices.append_array(PackedInt32Array([a,c,b,b,c,d]))
			else:
				indices.append_array(PackedInt32Array([a,b,c,b,d,c]))
	# Two disks: exterior bottom faces -Z, cavity floor faces +Z.
	for disk in range(2):
		var radius := base_r if disk == 0 else floor_r
		var z := -depth if disk == 0 else -depth + floor_thickness
		var n := Vector3.FORWARD if disk == 0 else Vector3.BACK
		var center := vertices.size()
		vertices.append(Vector3(0.0, 0.0, z))
		normals.append(n)
		uvs.append(Vector2(0.5, 0.5))
		for j in range(stride):
			var angle := TAU * float(j % sides) / float(sides)
			var radial := Vector2(cos(angle), sin(angle))
			vertices.append(Vector3(radial.x * radius, radial.y * radius, z))
			normals.append(n)
			uvs.append(Vector2(0.5, 0.5) + radial * 0.5)
		for j in range(sides):
			var a := center + 1 + j
			var b := a + 1
			if disk == 0:
				indices.append_array(PackedInt32Array([center,a,b]))
			else:
				indices.append_array(PackedInt32Array([center,b,a]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	if not Validator.validate_surface(arrays, 2.0).is_empty():
		return null
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
