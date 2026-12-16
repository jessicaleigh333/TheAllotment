extends RefCounted
## Fitted corrections over the existing imported rig. Shared immutable geometry;
## appearance materials, skeleton, animations and saved options remain per avatar.
static var cache: Dictionary = {}
const Validator := preload("res://assets/garden_art/procedural_mesh_validator.gd")

static func prepare(part: String, source: Mesh, skin: Skin, outfit: String = "dress", torso: Array[Mesh] = []) -> Mesh:
	if part not in ["Face","Neck","HairCap","BlouseBody","BodiceTrim","Hat","HatFlowers","Satchel","Apron","Forearm-1","Forearm1"] and not part.begins_with("Trouser"): return source
	var key := str(source.get_instance_id())+":"+part+":"+(outfit if part == "Apron" else "")
	if cache.has(key): return cache[key]
	var mesh: ArrayMesh
	match part:
		"Face", "Hat", "HatFlowers": mesh = _remap(source,part)
		"Neck": mesh = _neck(source,skin)
		"HairCap": mesh = _scalp(source,skin)
		"BlouseBody": mesh = _collar(source)
		"BodiceTrim": mesh = _pendant(source)
		"Apron": mesh = _apron(source,skin,outfit)
		"Satchel": mesh = _satchel(source,skin,torso)
		_:
			mesh = _trousers(source,skin,part) if part.begins_with("Trouser") else _cuff(source,skin,part)
	var errors := Validator.validate(mesh,2.5)
	if not errors.is_empty():
		push_error("Gardener fit rejected for "+part+": "+", ".join(errors))
		return source
	cache[key] = mesh
	return mesh

static func _bind(skin: Skin, name: String) -> int:
	for index in skin.get_bind_count():
		var actual := str(skin.get_bind_name(index))
		if actual == name or (name == "Neck" and actual.begins_with("Neck")): return index
	assert(false,"Missing existing gardener bind: "+name)
	return 0

static func _tool(material: Material) -> SurfaceTool:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(material)
	return tool

static func _vertex(tool: SurfaceTool, point: Vector3, normal: Vector3, uv: Vector2, skin: Skin, rigid: String = "") -> void:
	var first := "Hips"
	var second := "Chest"
	var fraction := smoothstep(.92,1.16,point.y)
	if rigid.begins_with("arm:"):
		var suffix := ".L" if rigid.ends_with("L") else ".R"
		first = "UpperArm"+suffix; second = "Forearm"+suffix; fraction = 1-smoothstep(.975,1.055,point.y)
	elif rigid.begins_with("pants:"):
		var suffix := ".L" if rigid.ends_with("L") else ".R"
		first = "Thigh"+suffix; second = "Shin"+suffix; fraction = 1-smoothstep(.40,.49,point.y)
	elif not rigid.is_empty(): first = rigid; second = rigid; fraction = 0
	elif point.y > 1.25:
		first = "Chest"; second = "Neck"; fraction = smoothstep(1.25,1.34,point.y)
		if point.y > 1.35:
			first = "Neck"; second = "Head"; fraction = smoothstep(1.35,1.425,point.y)
	tool.set_bones(PackedInt32Array([_bind(skin,first),_bind(skin,second),0,0]))
	tool.set_weights(PackedFloat32Array([1-fraction,fraction,0,0]))
	tool.set_normal(normal.normalized())
	tool.set_uv(uv)
	tool.add_vertex(point)

static func _quad(tool: SurfaceTool, points: Array, normals: Array, skin: Skin, rigid: String = "", uvs: Array = []) -> void:
	var coords := uvs if not uvs.is_empty() else [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)]
	for triangle in [[0,1,2],[0,2,3]]:
		var a: int = triangle[0]; var b: int = triangle[1]; var c: int = triangle[2]
		if (points[b]-points[a]).cross(points[c]-points[a]).dot(normals[a]+normals[b]+normals[c]) > 0:
			triangle = [a,c,b]
		for i in triangle: _vertex(tool,points[i],normals[i],coords[i],skin,rigid)

static func _finish(tool: SurfaceTool, mesh: ArrayMesh) -> void:
	tool.generate_tangents()
	tool.commit(mesh)

static func _copy(source: Mesh, surface: int, mesh: ArrayMesh) -> void:
	mesh.add_surface_from_arrays(source.surface_get_primitive_type(surface),source.surface_get_arrays(surface))
	mesh.surface_set_material(mesh.get_surface_count()-1,source.surface_get_material(surface))

static func _neck_point(point: Vector3) -> Vector3:
	var end := lerpf(1.415,1.375,smoothstep(-.01,.05,point.z))
	var blend := 1-smoothstep(1.355,end,point.y)
	if blend <= 0: return point
	var radial := Vector2(point.x/.050,(point.z+.005)/.052)
	if radial.length() > 0: radial = radial.normalized()
	var fitted := Vector3(radial.x*.0485,point.y,radial.y*.0505-.005)
	return point.lerp(fitted,blend)

static func _flower_point(point: Vector3) -> Vector3:
	# Rosettes face outward from the band rather than lying flat on its top.
	var centers := [Vector3(-.132,1.716,.084),Vector3(-.073,1.730,.125),Vector3(.009,1.727,.137)]
	var center: Vector3 = centers[0]
	for candidate in centers:
		if point.distance_squared_to(candidate) < point.distance_squared_to(center): center = candidate
	return center+(point-center).rotated(Vector3.RIGHT,.72)-Vector3.UP*.025

static func _map_arrays(arrays: Array, part: String) -> Array:
	var result := arrays.duplicate(true)
	var points: PackedVector3Array = result[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = result[Mesh.ARRAY_NORMAL]
	for index in points.size():
		var point := points[index]
		if part == "Face":
			points[index] = _neck_point(point)
			if normals.size() == points.size():
				var end := lerpf(1.415,1.380,smoothstep(-.01,.05,point.z))
				var blend := 1-smoothstep(1.355,end,point.y)
				var radial := Vector3(points[index].x/.050,0,(points[index].z+.005)/.052).normalized()
				normals[index] = normals[index].lerp(radial,blend).normalized()
		elif part == "Hat": points[index] = point-Vector3.UP*.025
		else:
			points[index] = _flower_point(point)
			if normals.size() == points.size(): normals[index] = normals[index].rotated(Vector3.RIGHT,.72)
	result[Mesh.ARRAY_VERTEX] = points
	result[Mesh.ARRAY_NORMAL] = normals
	return result

static func _remap(source: Mesh, part: String) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	mesh.blend_shape_mode = source.blend_shape_mode
	for index in source.get_blend_shape_count(): mesh.add_blend_shape(source.get_blend_shape_name(index))
	for surface in source.get_surface_count():
		var material := source.surface_get_material(surface)
		var change := part != "Face" or material.resource_name == "Skin"
		var arrays := source.surface_get_arrays(surface)
		var blends := source.surface_get_blend_shape_arrays(surface)
		if change:
			arrays = _map_arrays(arrays,part)
			for index in blends.size(): blends[index] = _map_arrays(blends[index],part)
		mesh.add_surface_from_arrays(source.surface_get_primitive_type(surface),arrays,blends)
		mesh.surface_set_material(surface,material)
	return mesh

static func _pendant(source: Mesh) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for surface in source.get_surface_count():
		var arrays := source.surface_get_arrays(surface).duplicate(true)
		if source.surface_get_material(surface).resource_name in ["Brass","Leaves"]:
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for index in points.size():
				if points[index].y > 1.18: points[index].z -= .009*(1-smoothstep(1.21,1.29,points[index].y))
			arrays[Mesh.ARRAY_VERTEX] = points
		mesh.add_surface_from_arrays(source.surface_get_primitive_type(surface),arrays)
		mesh.surface_set_material(surface,source.surface_get_material(surface))
	return mesh

static func _trousers(source: Mesh, skin: Skin, part: String) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var tool := _tool(source.surface_get_material(0))
	var left := part.ends_with("-1")
	var sign_x := -1.0 if left else 1.0
	var rings := [[.15,.041,.041],[.27,.044,.043],[.36,.046,.044],[.43,.056,.052],[.47,.059,.056]]
	if part.begins_with("TrouserUpper"):
		rings = [[.41,.056,.052],[.46,.058,.056],[.58,.066,.064],[.69,.075,.075],[.75,.085,.09],[.81,.09,.096]]
	for row in rings.size()-1:
		for col in 32:
			var points := []; var normals := []; var uvs := []
			for pair in [[col,row],[col+1,row],[col+1,row+1],[col,row+1]]:
				var angle: float = float(pair[0])/32*TAU
				var ring: Array = rings[pair[1]]
				points.append(Vector3(sign_x*.089+cos(angle)*ring[1],ring[0],sin(angle)*ring[2]))
				normals.append(Vector3(cos(angle),0,sin(angle)))
				uvs.append(Vector2(float(pair[0])/32,(.81-ring[0])/.66))
			_quad(tool,points,normals,skin,"pants:L" if left else "pants:R",uvs)
	_finish(tool,mesh)
	return mesh

static func _neck(source: Mesh, skin: Skin) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var tool := _tool(source.surface_get_material(0))
	var rings := [[1.245,.061,.060],[1.285,.055,.055],[1.345,.051,.054],[1.395,.051,.054],[1.43,.050,.054]]
	for row in rings.size()-1:
		for col in 40:
			var points := []; var normals := []
			for pair in [[col,row],[col+1,row],[col+1,row+1],[col,row+1]]:
				var angle: float = float(pair[0])/40*TAU
				var ring: Array = rings[pair[1]]
				points.append(Vector3(cos(angle)*ring[1],ring[0],sin(angle)*ring[2]-.005))
				normals.append(Vector3(cos(angle),0,sin(angle)))
			_quad(tool,points,normals,skin)
	_finish(tool,mesh)
	return mesh

static func _apron_point(u: float, v: float, dress: bool) -> Vector3:
	v = clampf(v,0,1)
	var width := lerpf(.125,.191,smoothstep(0,1,v))
	var depth := lerpf(.151,.258 if dress else .155,pow(v,.8))
	depth -= u*u*.035
	depth += sin(u*PI*4)*.0035*sin(v*PI*.8)
	return Vector3(u*width,.824-v*.408-.008*(1-u*u)*v,depth)

static func _apron_normal(u: float, v: float, dress: bool) -> Vector3:
	var across := _apron_point(u+.001,v,dress)-_apron_point(u-.001,v,dress)
	var down := _apron_point(u,v+.001,dress)-_apron_point(u,v-.001,dress)
	return down.cross(across).normalized()

static func _apron(source: Mesh, skin: Skin, outfit: String) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var dress := outfit == "dress"
	var cloth := _tool(source.surface_get_material(0))
	for row in 20:
		for col in 24:
			var points := []; var normals := []; var uvs := []
			for pair in [[col,row],[col+1,row],[col+1,row+1],[col,row+1]]:
				var u: float = float(pair[0])/24*2-1
				var v: float = float(pair[1])/20
				points.append(_apron_point(u,v,dress)); normals.append(_apron_normal(u,v,dress)); uvs.append(Vector2((u+1)*.5,v))
			_quad(cloth,points,normals,skin,"Hips",uvs)
	# A real fabric pocket follows the apron surface, with an open upper edge.
	for row in 6:
		for col in 12:
			var points := []; var normals := []; var uvs := []
			for pair in [[col,row],[col+1,row],[col+1,row+1],[col,row+1]]:
				var u: float = lerpf(-.37,.37,float(pair[0])/12)
				var v: float = lerpf(.31,.61,float(pair[1])/6)
				points.append(_apron_point(u,v,dress)+Vector3(0,0,.004)); normals.append(_apron_normal(u,v,dress)); uvs.append(Vector2((u+1)*.5,v))
			_quad(cloth,points,normals,skin,"Hips",uvs)
	_finish(cloth,mesh)
	var hem := _tool(source.surface_get_material(1))
	for edge in [-1,1]:
		var line := PackedVector3Array()
		for index in 25: line.append(_apron_point(edge*.976,float(index)/24,dress)+Vector3(0,0,.001))
		_tube(hem,line,.0012,skin,"Hips")
	var bottom := PackedVector3Array()
	for index in 33: bottom.append(_apron_point(float(index)/32*1.96-.98,.983,dress)+Vector3(0,0,.001))
	_tube(hem,bottom,.0012,skin,"Hips")
	for edge in [-1,1]:
		var seam := PackedVector3Array()
		for index in 13: seam.append(_apron_point(edge*.365,lerpf(.315,.607,float(index)/12),dress)+Vector3(0,0,.005))
		_tube(hem,seam,.0008,skin,"Hips")
	var pocket_edge := PackedVector3Array()
	for index in 17: pocket_edge.append(_apron_point(lerpf(-.365,.365,float(index)/16),.605,dress)+Vector3(0,0,.005))
	_tube(hem,pocket_edge,.0008,skin,"Hips")
	_finish(hem,mesh)
	return mesh

static func _append_arrays(base: Array, extra: Array) -> Array:
	var arrays := base.duplicate(true)
	extra = extra.duplicate(true)
	var offset: int = arrays[Mesh.ARRAY_VERTEX].size()
	# Imported surfaces are indexed, while SurfaceTool details are non-indexed.
	# Give both sets indices before merging so the added lining is actually drawn.
	var indexed_base: bool = arrays[Mesh.ARRAY_INDEX] != null and not arrays[Mesh.ARRAY_INDEX].is_empty()
	var indexed_extra: bool = extra[Mesh.ARRAY_INDEX] != null and not extra[Mesh.ARRAY_INDEX].is_empty()
	if indexed_base != indexed_extra:
		var indices := PackedInt32Array()
		indices.resize(extra[Mesh.ARRAY_VERTEX].size() if indexed_base else offset)
		for index in indices.size(): indices[index] = index
		if indexed_base: extra[Mesh.ARRAY_INDEX] = indices
		else: arrays[Mesh.ARRAY_INDEX] = indices
	for channel in Mesh.ARRAY_MAX:
		if extra[channel] == null: continue
		if arrays[channel] == null: arrays[channel] = extra[channel].duplicate(); continue
		if channel == Mesh.ARRAY_INDEX:
			var indices: PackedInt32Array = extra[channel].duplicate()
			for index in indices.size(): indices[index] += offset
			arrays[channel].append_array(indices)
		else: arrays[channel].append_array(extra[channel])
	return arrays

static func _scalp(source: Mesh, skin: Skin) -> ArrayMesh:
	# A fitted lining closes the exposed parting seam beneath the original waves.
	var lining := ArrayMesh.new()
	var tool := _tool(source.surface_get_material(0))
	for row in 10:
		for col in 40:
			var points := []; var normals := []; var uvs := []
			for pair in [[col,row],[col+1,row],[col+1,row+1],[col,row+1]]:
				var angle: float = float(pair[0])/40*TAU
				var polar: float = lerpf(.003,1.05,float(pair[1])/10)
				var normal := Vector3(sin(polar)*cos(angle),cos(polar),sin(polar)*sin(angle))
				points.append(Vector3(normal.x*.14,1.565+normal.y*.132,.006+normal.z*.13)); normals.append(normal); uvs.append(Vector2(float(pair[0])/40,float(pair[1])/10))
			_quad(tool,points,normals,skin,"Head",uvs)
	_finish(tool,lining)
	var mesh := ArrayMesh.new()
	mesh.blend_shape_mode = source.blend_shape_mode
	for index in source.get_blend_shape_count(): mesh.add_blend_shape(source.get_blend_shape_name(index))
	for surface in source.get_surface_count():
		var arrays := source.surface_get_arrays(surface)
		var shapes := source.surface_get_blend_shape_arrays(surface)
		if surface == 0:
			var extra := lining.surface_get_arrays(0)
			arrays = _append_arrays(arrays,extra)
			for index in shapes.size():
				var shape := extra.duplicate(true)
				for channel in Mesh.ARRAY_MAX:
					if channel not in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TANGENT]: shape[channel] = null
				var vertices: PackedVector3Array = shape[Mesh.ARRAY_VERTEX]
				for vertex in vertices.size():
					if source.get_blend_shape_name(index) == &"FaceWidth": vertices[vertex].x *= 1.13
					elif source.get_blend_shape_name(index) == &"FaceLength": vertices[vertex].y = 1.5+(vertices[vertex].y-1.5)*1.1
				shape[Mesh.ARRAY_VERTEX] = vertices
				shapes[index] = _append_arrays(shapes[index],shape)
		mesh.add_surface_from_arrays(source.surface_get_primitive_type(surface),arrays,shapes)
		mesh.surface_set_material(surface,source.surface_get_material(surface))
	return mesh

static func _root(parent: PackedInt32Array, index: int) -> int:
	while parent[index] != index: index = parent[index]
	return index

static func _collar(source: Mesh) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for surface in source.get_surface_count():
		var arrays := source.surface_get_arrays(surface).duplicate(true)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var parents := PackedInt32Array()
		parents.resize(vertices.size())
		for index in parents.size(): parents[index] = index
		for triangle in range(0,indices.size(),3):
			for corner in [1,2]: parents[_root(parents,indices[triangle+corner])] = _root(parents,indices[triangle])
		var groups := {}
		for index in vertices.size():
			var group := _root(parents,index)
			if not groups.has(group): groups[group] = []
			groups[group].append(index)
		for group in groups.values():
			if group.size() < 80 or group.size() > 160: continue
			var center := Vector3.ZERO
			for index in group: center += vertices[index]
			center /= group.size()
			# Flatten the old 2.4 cm bead trim into a restrained cloth scallop.
			for index in group:
				var delta: Vector3 = vertices[index]-center
				vertices[index] = center+Vector3(delta.x,delta.y*.4-.003,delta.z*.35)
				normals[index] = (normals[index]/Vector3(1,.4,.35)).normalized()
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_NORMAL] = normals
		mesh.add_surface_from_arrays(source.surface_get_primitive_type(surface),arrays)
		mesh.surface_set_material(surface,source.surface_get_material(surface))
	return mesh

static func _curve(points: Array) -> PackedVector3Array:
	var curve := Curve3D.new()
	curve.bake_interval = .012
	for i in points.size():
		var previous: Vector3 = points[maxi(0,i-1)]
		var next: Vector3 = points[mini(points.size()-1,i+1)]
		var handle := (next-previous)/6
		curve.add_point(points[i],-handle,handle)
	return curve.get_baked_points()

static func _tube(tool: SurfaceTool, line: PackedVector3Array, radius: float, skin: Skin, rigid: String = "") -> void:
	for index in line.size()-1:
		var tangent := (line[mini(index+1,line.size()-1)]-line[maxi(0,index-1)]).normalized()
		var side := tangent.cross(Vector3.FORWARD).normalized()
		if side.length() < .1: side = tangent.cross(Vector3.UP).normalized()
		var other := tangent.cross(side).normalized()
		for angle_index in 6:
			var points := []; var normals := []
			for pair in [[angle_index,index],[angle_index+1,index],[angle_index+1,index+1],[angle_index,index+1]]:
				var angle: float = float(pair[0])/6*TAU
				var normal := side*cos(angle)+other*sin(angle)
				points.append(line[pair[1]]+normal*radius); normals.append(normal)
			_quad(tool,points,normals,skin,rigid)

static func _torso_triangles(torso: Array[Mesh]) -> Array:
	var triangles := []
	for mesh in torso:
		for surface in mesh.get_surface_count():
			var arrays := mesh.surface_get_arrays(surface)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			for index in range(0,indices.size(),3): triangles.append([points[indices[index]],points[indices[index+1]],points[indices[index+2]]])
	return triangles

static func _fit_strap(line: PackedVector3Array, triangles: Array, clearance: float = .004) -> PackedVector3Array:
	for index in line.size():
		var point := line[index]
		if absf(point.x) > .181 or point.y < 1.01: continue # Free span to the bag.
		# Sweep outward from the torso, turning upward over the shoulder.
		# Project back onto the actual garment triangles instead of an ellipse.
		var outward := Vector3(0,maxf(0,point.y-1.16)*2,point.z).normalized()
		var origin := point+outward*.25
		var closest := INF
		var contact := point
		for triangle in triangles:
			var a: Vector3 = triangle[0]; var b: Vector3 = triangle[1]; var c: Vector3 = triangle[2]
			if point.x < minf(a.x,minf(b.x,c.x)) or point.x > maxf(a.x,maxf(b.x,c.x)): continue
			var hit = Geometry3D.ray_intersects_triangle(origin,-outward,a,b,c)
			if hit == null: continue
			var distance: float = origin.distance_squared_to(hit)
			if distance < closest:
				closest = distance
				contact = hit
		if is_finite(closest): line[index] = contact+outward*clearance
	return line

static func _strap_line(triangles: Array) -> PackedVector3Array:
	var line := _curve([Vector3(-.27,.844,.035),Vector3(-.20,.91,.075),Vector3(-.08,1.04,.155),Vector3(.055,1.17,.155),Vector3(.147,1.245,.075),Vector3(.153,1.246,-.025),Vector3(.115,1.20,-.126),Vector3(.015,1.10,-.148),Vector3(-.12,.97,-.09),Vector3(-.23,.87,-.075),Vector3(-.30,.844,-.065)])
	line = _fit_strap(line,triangles)
	# At the tapered waist a projection can suddenly begin hitting the garment.
	# Bridge the free spans to their fitted endpoints instead of snapping them
	# across the side silhouette. The upper section still follows the garment.
	var first := 0; var last := line.size()-1
	while line[first].y < 1.01: first += 1
	while line[last].y < 1.01: last -= 1
	for index in first:
		var t := (line[index].y-line[0].y)/(line[first].y-line[0].y)
		line[index].z = lerpf(line[0].z,line[first].z,smoothstep(0,1,t))
	for index in range(last+1,line.size()):
		var t := (line[index].y-line[-1].y)/(line[last].y-line[-1].y)
		line[index].z = lerpf(line[-1].z,line[last].z,smoothstep(0,1,t))
	return line

static func _satchel(source: Mesh, skin: Skin, torso: Array[Mesh]) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	_copy(source,0,mesh)
	var leather := _tool(source.surface_get_material(1))
	# Keep the existing rounded bag/buckle; replace the truncated diagonal bar
	# with one continuous, slim strap over the shoulder and around the back.
	var triangles := _torso_triangles(torso)
	var line := _strap_line(triangles)
	for index in line.size()-1:
		var tangent := (line[index+1]-line[index]).normalized()
		var outward := Vector3(0,maxf(0,line[index].y-1.16)*2,line[index].z).normalized()
		var side := tangent.cross(outward).normalized()
		var depth := side.cross(tangent).normalized()
		var p: Vector3 = line[index]
		var q: Vector3 = line[index+1]
		var across := side*.0105
		var thickness := depth*.0015
		var outer := _fit_strap(PackedVector3Array([p-across+thickness,p+across+thickness,q+across+thickness,q-across+thickness]),triangles,.0055)
		var inner := _fit_strap(PackedVector3Array([p-across-thickness,p+across-thickness,q+across-thickness,q-across-thickness]),triangles,.0025)
		_quad(leather,Array(outer),[depth,depth,depth,depth],skin)
		_quad(leather,[inner[1],inner[0],inner[3],inner[2]],[-depth,-depth,-depth,-depth],skin)
		_quad(leather,[inner[0],outer[0],outer[3],inner[3]],[-side,-side,-side,-side],skin)
		_quad(leather,[outer[1],inner[1],inner[2],outer[2]],[side,side,side,side],skin)
	_quad(leather,[Vector3(-.343,.842,.030),Vector3(-.202,.842,.030),Vector3(-.212,.766,.033),Vector3(-.333,.766,.033)],[Vector3.BACK,Vector3.BACK,Vector3.BACK,Vector3.BACK],skin,"Hips")
	_finish(leather,mesh)
	_copy(source,2,mesh)
	_copy(source,3,mesh)
	return mesh

static func _cuff(source: Mesh, skin: Skin, part: String) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	_copy(source,0,mesh)
	var sign_x := -1.0 if part == "Forearm-1" else 1.0
	var bone := "Forearm.L" if sign_x < 0 else "Forearm.R"
	var leather := _tool(source.surface_get_material(1))
	for ring in 3:
		for col in 32:
			var points := []; var normals := []
			for pair in [[col,ring],[col+1,ring],[col+1,ring+1],[col,ring+1]]:
				var y: float = lerpf(.818,.867,float(pair[1])/3)
				var angle: float = float(pair[0])/32*TAU
				var x := sign_x*(.281-(y-.818)*.12)
				points.append(Vector3(x+cos(angle)*.025,y,.028+sin(angle)*.026))
				normals.append(Vector3(cos(angle),0,sin(angle)))
			_quad(leather,points,normals,skin,bone)
	_finish(leather,mesh)
	var thread := _tool(source.surface_get_material(2))
	for y in [.823,.862]:
		var line := PackedVector3Array()
		for col in 33:
			var angle := float(col)/32*TAU
			line.append(Vector3(sign_x*(.281-(y-.818)*.12)+cos(angle)*.0255,y,.028+sin(angle)*.0265))
		_tube(thread,line,.00065,skin,bone)
	_finish(thread,mesh)
	return mesh
