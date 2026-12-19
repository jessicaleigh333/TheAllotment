extends SceneTree
const Appearance := preload("res://features/avatar/appearance.gd")
func _initialize() -> void: call_deferred("verify")
func verify_surface(mesh: Mesh, surface: int, skin: Skin, clockwise: bool = false, context: String = "") -> void:
	var arrays := mesh.surface_get_arrays(surface)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	assert(not vertices.is_empty() and normals.size() == vertices.size())
	assert(bones.size() == vertices.size()*4 and weights.size() == bones.size())
	for index in vertices.size():
		assert(vertices[index].is_finite() and normals[index].is_finite())
		assert(normals[index].length() > .9 and normals[index].length() < 1.1)
		var total := 0.0
		for influence in 4:
			var offset := index*4+influence
			assert(bones[offset] >= 0 and bones[offset] < skin.get_bind_count())
			assert(weights[offset] >= 0 and weights[offset] <= 1)
			total += weights[offset]
		# Imported GPU weights are quantized to 16 bits per influence.
		assert(absf(total-1.0) < .0001,"Accessory lost normalized rig weights: "+str(total))
	if clockwise:
		var indices := PackedInt32Array()
		if arrays[Mesh.ARRAY_INDEX] != null: indices = arrays[Mesh.ARRAY_INDEX]
		if indices.is_empty():
			indices.resize(vertices.size())
			for index in indices.size(): indices[index] = index
		for index in range(0,indices.size(),3):
			var a := indices[index]; var b := indices[index+1]; var c := indices[index+2]
			var cross := (vertices[b]-vertices[a]).cross(vertices[c]-vertices[a])
			assert(cross.dot(normals[a]+normals[b]+normals[c]) <= .000001,"Fitted surface faces inward: "+context+" triangle "+str(index/3))
func verify_strap_contact(visual: Node3D) -> void:
	var fitter = load("res://assets/characters/gardener/fitted_details.gd")
	var centerline: PackedVector3Array = fitter._strap_line(fitter._torso_triangles(visual.torso_sources))
	for index in range(1,centerline.size()):
		assert(centerline[index].distance_to(centerline[index-1]) < .025,"Strap jumps at the tapered waist/free span")
	var faces: PackedVector3Array = visual.meshes.Bodice.mesh.get_faces()
	faces.append_array(visual.meshes.BlouseBody.mesh.get_faces())
	var strap: PackedVector3Array = visual.meshes.Satchel.mesh.surface_get_arrays(1)[Mesh.ARRAY_VERTEX]
	var checked := [0,0]
	for index in range(0,strap.size(),24):
		var point := strap[index]
		if point.y < 1.035 or point.y > 1.13 or absf(point.x) > .1: continue
		var front := point.z > 0
		var origin := Vector3(point.x,point.y,.4 if front else -.4)
		var direction := Vector3.FORWARD if front else Vector3.BACK
		var depth := -INF if front else INF
		for face in range(0,faces.size(),3):
			var hit = Geometry3D.ray_intersects_triangle(origin,direction,faces[face],faces[face+1],faces[face+2])
			if hit != null: depth = maxf(depth,hit.z) if front else minf(depth,hit.z)
		assert(is_finite(depth))
		assert(absf(point.z-depth) < .014,"Shoulder strap floats away from actual garment surface")
		assert((point.z-depth)*(1 if front else -1) > -.0005,"Garment cuts through the shoulder strap")
		checked[0 if front else 1] += 1
	assert(checked[0] > 1 and checked[1] > 1,"Front and rear strap contacts were not inspected")

func verify() -> void:
	var scene := load("res://assets/characters/gardener/gardener_visual.tscn")
	var first = scene.instantiate()
	var second = scene.instantiate()
	root.add_child(first)
	root.add_child(second)
	await process_frame
	assert(first.meshes.size() == 44 and second.meshes.size() == 44)
	var cap: Mesh = first.meshes.HairCap.mesh
	var cap_indices: PackedInt32Array = cap.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
	assert(cap_indices[cap_indices.size()-1] > cap.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()-10,"Added hair lining has no render indices")
	verify_strap_contact(first)
	var soft = load("res://assets/characters/gardener/soft_forms.gd")
	for left in [true,false]:
		# Both independently skinned arm sections meet on exactly the same ring.
		var suffix := "-1" if left else "1"
		var upper: Mesh = first.meshes["UpperArm"+suffix].mesh
		var lower: Mesh = first.meshes["Forearm"+suffix].mesh
		var upper_ring := {}; var lower_ring := {}
		for pair in [[upper,upper_ring],[lower,lower_ring]]:
			var arrays: Array = pair[0].surface_get_arrays(0)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for index in vertices.size():
				if absf(vertices[index].y-1.01) < .00001:
					pair[1][soft._normal_key(vertices[index])] = [arrays[Mesh.ARRAY_NORMAL][index],arrays[Mesh.ARRAY_WEIGHTS].slice(index*4,index*4+4)]
		assert(upper_ring.size() >= 40 and upper_ring.size() == lower_ring.size(),"Open elbow seam")
		for key in upper_ring:
			assert(lower_ring.has(key) and upper_ring[key][0].dot(lower_ring[key][0]) > .999 and upper_ring[key][1] == lower_ring[key][1],"Elbow normals/skin weights diverged")
		for y in [1.055,1.10,1.15,1.19]:
			var t: float = (y-1.045)/.175
			for angle in range(0,360,30):
				var arm: Vector3 = soft._arm_point(y,deg_to_rad(angle),left)
				var center: Vector3 = soft._sleeve_point(t,0,left).lerp(soft._sleeve_point(t,PI,left),.5)
				var rx: float = absf(soft._sleeve_point(t,0,left).x-center.x)
				var rz: float = absf(soft._sleeve_point(t,PI*.5,left).z-center.z)
				assert(pow((arm.x-center.x)/rx,2)+pow((arm.z-center.z)/rz,2) < 1.0,"Skin clips through cloth sleeve")
	# Front-on accessory overlap: the satchel buckle must stay behind the palm.
	var palm_faces: PackedVector3Array = first.meshes["Hands-1"].mesh.get_faces()
	var brass_arrays: Array = first.meshes.Satchel.mesh.surface_get_arrays(2)
	var brass_points: PackedVector3Array = brass_arrays[Mesh.ARRAY_VERTEX]
	var buckle_front := -INF
	for point in brass_points: buckle_front = maxf(buckle_front,point.z)
	for x in [-.278,-.272,-.266]:
		var palm_front := -INF
		for face_index in range(0,palm_faces.size(),3):
			var hit = Geometry3D.ray_intersects_triangle(Vector3(x,.789,.20),Vector3.FORWARD,palm_faces[face_index],palm_faces[face_index+1],palm_faces[face_index+2])
			if hit != null: palm_front = maxf(palm_front,hit.z)
		assert(palm_front > buckle_front+.005,"Satchel buckle protrudes through relaxed palm")
	var lip_material: ShaderMaterial = first.meshes.Face.get_surface_override_material(1)
	assert(lip_material != null and lip_material.get_shader_parameter("face_detail") == true,"Lips lost shared feathered complexion shading")
	assert(lip_material.get_shader_parameter("tint") == Color.html(Appearance.defaults().skin_color))

	for name in ["UpperArm-1","UpperArm1","Hands-1","Hands1","Sleeve-1","Sleeve1","Face","Neck","HairCap","BlouseBody","BodiceTrim","Hat","HatFlowers","Satchel","Apron","Forearm-1","Forearm1","TrouserUpper-1","TrouserUpper1","TrouserLower-1","TrouserLower1"]:
		var node: MeshInstance3D = first.meshes[name]
		assert(node.mesh == second.meshes[name].mesh,"Immutable fit geometry was duplicated")
		assert(node.skin != null and not node.skeleton.is_empty())
		for surface in node.mesh.get_surface_count():
			verify_surface(node.mesh,surface,node.skin,name in ["Neck","Apron","UpperArm-1","UpperArm1","Hands-1","Hands1","Sleeve-1","Sleeve1"] or name.begins_with("Trouser") or name.begins_with("Forearm") or (name == "Satchel" and surface == 1),name+"/"+str(surface))
		for surface in node.mesh.get_surface_count():
			for blend in node.mesh.surface_get_blend_shape_arrays(surface):
				assert(blend[Mesh.ARRAY_VERTEX].size() == node.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX].size(),"Fitted hair/headwear lost a morph surface")
	var dress_mesh: Mesh = first.meshes.Apron.mesh
	var dress_depth := dress_mesh.get_aabb().size.z
	var look := Appearance.defaults()
	look.outfit_style = "trousers"
	look.apron_enabled = true
	look.skin_color = "65432fff"
	look.lip_color = "8f424fff"
	look.hair_color = "352c26ff"
	look.hat_color = "cba76aff"
	assert(first.apply_appearance(look))
	assert(first.meshes.Face.get_surface_override_material(1).get_shader_parameter("lip_tint") == Color.html(look.lip_color))
	assert(second.meshes.Face.get_surface_override_material(1).get_shader_parameter("lip_tint") == Color.html(Appearance.defaults().lip_color))
	assert(first.meshes.Apron.mesh != dress_mesh and second.meshes.Apron.mesh == dress_mesh)
	assert(first.meshes.Apron.mesh.get_aabb().size.z < dress_depth,"Apron did not refit from skirt to trousers")
	assert(first.meshes.Apron.visible and first.meshes.TrouserUpper1.visible and not first.meshes.Skirt.visible)
	# Lower neck edges must fit inside the continuous replacement neck.
	var face: Mesh = first.meshes.Face.mesh
	var points: PackedVector3Array = face.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for point in points:
		if point.y < 1.355:
			assert(absf(point.x) < .050 and absf(point.z+.005) < .053,"Open anatomical neck edge still projects outside the fitted neck")
	for shape in [0.0,1.0]:
		look.face_width = shape
		look.face_length = shape
		assert(first.apply_appearance(look))
		for part in ["Face","HairCap","Hat","HatFlowers"]:
			var node: MeshInstance3D = first.meshes[part]
			var width: int = node.find_blend_shape_by_name("FaceWidth")
			assert(width >= 0 and is_equal_approx(node.get_blend_shape_value(width),shape))
	first.set_motion(true)
	first.animator.advance(.4)
	await process_frame
	assert(first.animation_names.has("walk") and second.current_motion == "idle")
	assert(second.appearance == Appearance.defaults(),"A fitted appearance changed another avatar")
	assert(first.apply_appearance(Appearance.defaults()))
	assert(first.meshes.Apron.mesh == dress_mesh)
	first.queue_free()
	second.queue_free()
	await process_frame
	print("PASS avatar fit: shared immutable geometry, finite outward surfaces, normalized skeleton weights, retained morphs/dyes, continuous neck, outfit-specific apron and existing animation/options")
	quit()
