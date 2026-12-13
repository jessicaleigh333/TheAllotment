class_name ProceduralMeshValidator
extends RefCounted
## Local mesh-space metres. The limit applies to each AABB axis, not its diagonal.

static func validate(mesh: Mesh, maximum_extent_m: float) -> PackedStringArray:
	var errors := PackedStringArray()
	if mesh==null:
		errors.append("Missing mesh")
		return errors
	if not is_finite(maximum_extent_m) or maximum_extent_m<=0:
		errors.append("Invalid extent limit")
		return errors
	if mesh.get_surface_count()==0:
		errors.append("Mesh has no surfaces")
		return errors
	if not mesh is ArrayMesh and not mesh is PrimitiveMesh:
		return PackedStringArray(["Mesh type has no inspectable surface topology"])
	var actual_bounds := AABB()
	var have_vertices := false
	for surface in mesh.get_surface_count():
		var primitive: int = (mesh as ArrayMesh).surface_get_primitive_type(surface) if mesh is ArrayMesh else Mesh.PRIMITIVE_TRIANGLES
		if mesh is PointMesh: primitive = Mesh.PRIMITIVE_POINTS
		var arrays := mesh.surface_get_arrays(surface)
		for error in validate_surface(arrays,maximum_extent_m,primitive):
			errors.append("Surface %d: %s" % [surface,error])
		if arrays.size()==Mesh.ARRAY_MAX and arrays[Mesh.ARRAY_VERTEX] is PackedVector3Array:
			for vertex in arrays[Mesh.ARRAY_VERTEX]:
				if not vertex.is_finite(): continue
				actual_bounds = actual_bounds.expand(vertex) if have_vertices else AABB(vertex,Vector3.ZERO)
				have_vertices = true
	if have_vertices: errors.append_array(validate_bounds(actual_bounds,maximum_extent_m))
	errors.append_array(validate_bounds(mesh.get_aabb(),maximum_extent_m))
	return errors

static func validate_surface(arrays: Array, maximum_extent_m: float, primitive: int = Mesh.PRIMITIVE_TRIANGLES) -> PackedStringArray:
	var errors := PackedStringArray()
	if not is_finite(maximum_extent_m) or maximum_extent_m<=0:
		return PackedStringArray(["Invalid extent limit"])
	if arrays.size()!=Mesh.ARRAY_MAX:
		return PackedStringArray(["Incomplete surface arrays"])
	var vertices = arrays[Mesh.ARRAY_VERTEX]
	if not vertices is PackedVector3Array or vertices.is_empty():
		return PackedStringArray(["Empty or invalid vertex array"])
	var finite := true
	for vertex in vertices:
		if not vertex.is_finite():
			errors.append("Non-finite vertex")
			finite = false
			break
	if finite:
		var bounds := AABB(vertices[0],Vector3.ZERO)
		for vertex in vertices: bounds = bounds.expand(vertex)
		errors.append_array(validate_bounds(bounds,maximum_extent_m))
	var count: int = vertices.size()
	for pair in [[Mesh.ARRAY_NORMAL,TYPE_PACKED_VECTOR3_ARRAY,"normal"],[Mesh.ARRAY_TEX_UV,TYPE_PACKED_VECTOR2_ARRAY,"UV"],[Mesh.ARRAY_COLOR,TYPE_PACKED_COLOR_ARRAY,"color"]]:
		var values = arrays[pair[0]]
		if values==null: continue
		if typeof(values)!=pair[1]:
			errors.append("Invalid %s array type" % pair[2])
			continue
		if values.is_empty(): continue
		if values.size()!=vertices.size(): errors.append("Mismatched %s array length" % pair[2])
		for value in values:
			var valid: bool = (is_finite(value.r) and is_finite(value.g) and is_finite(value.b) and is_finite(value.a)) if value is Color else value.is_finite()
			if not valid:
				errors.append("Non-finite %s" % pair[2])
				break
	var indices = arrays[Mesh.ARRAY_INDEX]
	if indices!=null:
		if not indices is PackedInt32Array:
			errors.append("Invalid index array type")
		elif not indices.is_empty():
			count = indices.size()
			for index in indices:
				if index<0 or index>=vertices.size():
					errors.append("Index outside vertex array")
					break
	if primitive==Mesh.PRIMITIVE_TRIANGLES and count%3!=0: errors.append("Incomplete triangle")
	elif primitive==Mesh.PRIMITIVE_LINES and count%2!=0: errors.append("Incomplete line")
	elif primitive==Mesh.PRIMITIVE_TRIANGLE_STRIP and count<3: errors.append("Incomplete triangle strip")
	elif primitive==Mesh.PRIMITIVE_LINE_STRIP and count<2: errors.append("Incomplete line strip")
	elif primitive not in [Mesh.PRIMITIVE_POINTS,Mesh.PRIMITIVE_LINES,Mesh.PRIMITIVE_LINE_STRIP,Mesh.PRIMITIVE_TRIANGLES,Mesh.PRIMITIVE_TRIANGLE_STRIP]: errors.append("Unsupported primitive")
	return errors

static func validate_bounds(bounds: AABB, limit: float) -> PackedStringArray:
	if not is_finite(limit) or limit<=0: return PackedStringArray(["Invalid extent limit"])
	if not bounds.position.is_finite() or not bounds.size.is_finite(): return PackedStringArray(["Non-finite bounds"])
	if minf(bounds.size.x,minf(bounds.size.y,bounds.size.z))<0: return PackedStringArray(["Negative bounds size"])
	var extent := maxf(bounds.size.x,maxf(bounds.size.y,bounds.size.z))
	if extent<=0: return PackedStringArray(["Collapsed geometry"])
	if extent>limit: return PackedStringArray(["Geometry exceeds extent limit"])
	return PackedStringArray()
