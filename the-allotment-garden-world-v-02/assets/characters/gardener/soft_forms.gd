extends RefCounted
## Soft anatomical correctives on the existing rig, cached across all avatars.
const Fit := preload("res://assets/characters/gardener/fitted_details.gd")
const Validator := preload("res://assets/garden_art/procedural_mesh_validator.gd")
static var cache: Dictionary = {}

static func prepare(part: String, source: Mesh, skin: Skin) -> Mesh:
	if part not in ["Face","UpperArm-1","UpperArm1","Forearm-1","Forearm1","Hands-1","Hands1","Sleeve-1","Sleeve1"]: return source
	var key := str(source.get_instance_id())+":"+part
	if cache.has(key): return cache[key]
	var result: ArrayMesh
	if part == "Face": result = _face(source)
	elif part.begins_with("Sleeve"): result = _sleeve(source,skin,part.ends_with("-1"))
	elif part.begins_with("Hands"): result = _hand(source,skin,part.ends_with("-1"))
	else: result = _arm(source,skin,part)
	var errors := Validator.validate(result,2.5)
	if not errors.is_empty():
		push_error("Soft gardener form rejected for "+part+": "+", ".join(errors))
		return source
	cache[key] = result
	return result

static func face_point(point: Vector3) -> Vector3:
	var result := point
	var front := smoothstep(.015,.075,point.z)
	# A rounded lower jaw and gently lifted chin replace the triangular taper.
	var jaw := exp(-pow((point.y-1.416)/.032,2))*front
	result.x *= 1.0+.09*jaw
	result.y += .010*exp(-pow((point.y-1.383)/.020,2))*front
	result.x += .003*tanh(point.x/.012)*exp(-pow((point.y-1.405)/.023,2))*front
	# Subtle cheek fullness, fading out before eyes, ears and headwear.
	result.z += .0025*exp(-pow((absf(point.x)-.064)/.032,2)-pow((point.y-1.49)/.024,2))*front
	# Soften the hard polygonal lip ridges into a continuous muzzle surface.
	var x := point.x/.048
	var y := point.y-1.4615
	var blend := exp(-pow(x,4)-pow(y/.023,4))*.72*front
	var profile := maxf(0,1-pow(point.x/.045,2))
	var rolls := .0045*exp(-pow((y-.005)/.005,2))+.005*exp(-pow((y+.006)/.006,2))
	var target := .109+profile*rolls-.001*exp(-pow(y/.0018,2))
	result.z = lerpf(result.z,target,blend)
	return result

static func _normal_key(point: Vector3) -> Vector3i:
	return Vector3i(roundi(point.x*1000000),roundi(point.y*1000000),roundi(point.z*1000000))

static func _face(source: Mesh) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	mesh.blend_shape_mode = source.blend_shape_mode
	for shape in source.get_blend_shape_count(): mesh.add_blend_shape(source.get_blend_shape_name(shape))
	var surfaces := []; var morphs := []; var keys := []
	for surface in source.get_surface_count():
		var arrays := source.surface_get_arrays(surface).duplicate(true)
		var original: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX].duplicate()
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var seam_keys := []
		for index in points.size():
			seam_keys.append(_normal_key(points[index]))
			points[index] = face_point(points[index])
		arrays[Mesh.ARRAY_VERTEX] = points
		var shapes := source.surface_get_blend_shape_arrays(surface).duplicate(true)
		for shape in shapes:
			var target: PackedVector3Array = shape[Mesh.ARRAY_VERTEX]
			for index in target.size(): target[index] += points[index]-original[index]
			shape[Mesh.ARRAY_VERTEX] = target
		surfaces.append(arrays); morphs.append(shapes); keys.append(seam_keys)
	# Smooth normals across material boundaries, including all absolute morphs.
	for variant in range(-1,source.get_blend_shape_count()):
		var sums := {}
		for surface in surfaces.size():
			var arrays: Array = surfaces[surface] if variant < 0 else morphs[surface][variant]
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var old: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			var indices: PackedInt32Array = surfaces[surface][Mesh.ARRAY_INDEX]
			for triangle in range(0,indices.size(),3):
				var a := indices[triangle]; var b := indices[triangle+1]; var c := indices[triangle+2]
				var normal := (points[c]-points[a]).cross(points[b]-points[a])
				if normal.dot(old[a]+old[b]+old[c]) < 0: normal = -normal
				for index in [a,b,c]:
					var key: Vector3i = keys[surface][index]
					sums[key] = sums.get(key,Vector3.ZERO)+normal
		for surface in surfaces.size():
			var arrays: Array = surfaces[surface] if variant < 0 else morphs[surface][variant]
			var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			for index in normals.size():
				var normal: Vector3 = sums[keys[surface][index]]
				if normal.length_squared() > .00000000000001: normals[index] = normals[index].lerp(normal.normalized(),.4).normalized()
			arrays[Mesh.ARRAY_NORMAL] = normals
	for surface in surfaces.size():
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,surfaces[surface],morphs[surface])
		mesh.surface_set_material(surface,source.surface_get_material(surface))
	return mesh

# One continuous silhouette through the elbow; both mesh pieces share the
# exact seam and skeleton weights. Cuffs remain the already fitted originals.
static func _arm_point(y: float, angle: float, left: bool) -> Vector3:
	var t := clampf((y-.818)/.38,0,1)
	var center_x := .280-.075*pow(clampf((y-.90)/.30,0,1),1.5)
	var radius := .019+.008*sin(t*PI*.8)-.004*exp(-pow((y-1.015)/.035,2))
	var depth := radius*.90
	return Vector3((-1 if left else 1)*center_x+cos(angle)*radius,y,.027*(1-smoothstep(1.01,1.10,y))+sin(angle)*depth)

static func _arm_normal(y: float, angle: float, left: bool) -> Vector3:
	var across := _arm_point(y,angle+.001,left)-_arm_point(y,angle-.001,left)
	var up := _arm_point(y+.0001,angle,left)-_arm_point(y-.0001,angle,left)
	return up.cross(across).normalized()

static func _arm(source: Mesh, skin: Skin, part: String) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var tool := Fit._tool(source.surface_get_material(0))
	var left := part.ends_with("-1")
	var upper := part.begins_with("Upper")
	var low := 1.01 if upper else .815
	var high := 1.198 if upper else 1.01
	for row in 24:
		for col in 40:
			var points := []; var normals := []; var uvs := []
			for pair in [[col,row],[col+1,row],[col+1,row+1],[col,row+1]]:
				var y := lerpf(low,high,float(pair[1])/24)
				var angle := float(pair[0])/40*TAU
				points.append(_arm_point(y,angle,left)); normals.append(_arm_normal(y,angle,left)); uvs.append(Vector2(float(pair[0])/40,(y-.815)/.383))
			Fit._quad(tool,points,normals,skin,"arm:L" if left else "arm:R",uvs)
	Fit._finish(tool,mesh)
	for surface in range(1,source.get_surface_count()): Fit._copy(source,surface,mesh)
	return mesh

static func _ellipsoid(tool: SurfaceTool, center: Vector3, radius: Vector3, skin: Skin, bone: String) -> void:
	for row in 16:
		for col in 24:
			var points := []; var normals := []
			for pair in [[col,row],[col+1,row],[col+1,row+1],[col,row+1]]:
				var a: float = float(pair[0])/24*TAU
				var b: float = lerpf(.001,PI-.001,float(pair[1])/16)
				var unit := Vector3(sin(b)*cos(a),cos(b),sin(b)*sin(a))
				points.append(center+unit*radius); normals.append((unit/radius).normalized())
			Fit._quad(tool,points,normals,skin,bone)

static func _hand(source: Mesh, skin: Skin, left: bool) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var tool := Fit._tool(source.surface_get_material(0))
	var sign_x := -1.0 if left else 1.0
	var bone := "Forearm.L" if left else "Forearm.R"
	# A flattened palm with a relaxed finger silhouette replaces the oval fist.
	_ellipsoid(tool,Vector3(sign_x*.280,.786,.057),Vector3(.024,.039,.015),skin,bone)
	var lengths := [.032,.043,.040,.032]
	for finger in 4:
		var x := sign_x*(.261+float(finger)*.012)
		var length: float = lengths[finger]
		_ellipsoid(tool,Vector3(x,.759-length*.33,.064),Vector3(.006,length*.65,.010),skin,bone)
	_ellipsoid(tool,Vector3(sign_x*.251,.781,.066),Vector3(.010,.022,.012),skin,bone)
	Fit._finish(tool,mesh)
	return mesh


static func _sleeve_point(t: float, angle: float, left: bool) -> Vector3:
	var volume := pow(maxf(0,sin(clampf(t,0,1)*PI)),.7)
	var radius_x := .033+.019*volume-.007*t
	var radius_z := .029+.020*volume-.004*t
	var gather := .0015*cos(angle*12)*pow(1-clampf(t,0,1),3)
	var center_x := lerpf(.263,.192,t)
	return Vector3((-1 if left else 1)*center_x+cos(angle)*(radius_x+gather),lerpf(1.045,1.22,t),.007+sin(angle)*(radius_z+gather))

static func _sleeve_normal(t: float, angle: float, left: bool) -> Vector3:
	var across := _sleeve_point(t,angle+.001,left)-_sleeve_point(t,angle-.001,left)
	var up := _sleeve_point(t+.0001,angle,left)-_sleeve_point(t-.0001,angle,left)
	return up.cross(across).normalized()

static func _sleeve(source: Mesh, skin: Skin, left: bool) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for surface in 2:
		var tool := Fit._tool(source.surface_get_material(surface))
		for row in (24 if surface == 0 else 3):
			for col in 48:
				var points := []; var normals := []; var uvs := []
				for pair in [[col,row],[col+1,row],[col+1,row+1],[col,row+1]]:
					var t := float(pair[1])/24 if surface == 0 else float(pair[1])/3*.045
					var angle := float(pair[0])/48*TAU
					var point := _sleeve_point(t,angle,left)
					var normal := _sleeve_normal(t,angle,left)
					if surface == 1: point += Vector3(cos(angle),0,sin(angle))*.0012
					points.append(point); normals.append(normal); uvs.append(Vector2(float(pair[0])/48,t))
				Fit._quad(tool,points,normals,skin,"arm:L" if left else "arm:R",uvs)
		Fit._finish(tool,mesh)
	return mesh
