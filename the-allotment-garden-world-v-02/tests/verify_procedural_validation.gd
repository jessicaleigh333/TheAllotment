extends SceneTree
const Validator := preload("res://assets/garden_art/procedural_mesh_validator.gd")
const Organs := preload("res://assets/garden_art/procedural_organ_visibility.gd")
const Builder := preload("res://assets/garden_art/mesh_builder.gd")
const Art := preload("res://assets/garden_art/garden_library.gd")

func surface(vertices: PackedVector3Array) -> Array:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	return arrays

func _initialize() -> void:
	call_deferred("verify")

func verify() -> void:
	assert(Validator.validate(null,1).has("Missing mesh"))
	for limit in [0.0,-1.0,NAN,INF]: assert(Validator.validate(BoxMesh.new(),limit).has("Invalid extent limit"))
	assert(Validator.validate(ArrayMesh.new(),1).has("Mesh has no surfaces"))
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	assert(Validator.validate(box,1).is_empty(),"A unit cube has one-metre axes, despite a longer diagonal")
	assert(not Validator.validate(box,.9).is_empty())
	assert(not Validator.validate_surface([],1).is_empty())
	assert(not Validator.validate_surface(surface(PackedVector3Array()),1).is_empty())
	assert(Validator.validate_surface(surface(PackedVector3Array([Vector3.ZERO,Vector3.ZERO,Vector3.ZERO])),1).has("Collapsed geometry"))
	var triangle := surface(PackedVector3Array([Vector3.ZERO,Vector3.RIGHT,Vector3.UP]))
	assert(Validator.validate_surface(triangle,1).is_empty())
	var separated := ArrayMesh.new()
	separated.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,triangle)
	var distant := triangle.duplicate(true)
	for index in distant[Mesh.ARRAY_VERTEX].size(): distant[Mesh.ARRAY_VERTEX][index] += Vector3.RIGHT*100
	separated.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,distant)
	separated.custom_aabb = AABB(Vector3.ZERO,Vector3.ONE)
	assert(not Validator.validate(separated,2).is_empty(),"Custom AABB concealed the mesh's actual extent")
	for bad in [Vector3(NAN,0,0),Vector3(0,INF,0)]:
		var broken := triangle.duplicate(true)
		broken[Mesh.ARRAY_VERTEX][1] = bad
		assert(Validator.validate_surface(broken,1).has("Non-finite vertex"))
	var broken := triangle.duplicate(true)
	broken[Mesh.ARRAY_INDEX] = PackedInt32Array([0,1,3])
	assert(Validator.validate_surface(broken,1).has("Index outside vertex array"))
	broken[Mesh.ARRAY_INDEX] = PackedInt32Array([0,1])
	assert(Validator.validate_surface(broken,1).has("Incomplete triangle"))
	broken = triangle.duplicate(true)
	broken[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.UP])
	assert(Validator.validate_surface(broken,1).has("Mismatched normal array length"))
	broken[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.UP,Vector3(NAN,0,0),Vector3.UP])
	assert(Validator.validate_surface(broken,1).has("Non-finite normal"))
	assert(Validator.validate_bounds(AABB(Vector3(INF,0,0),Vector3.ONE),1).has("Non-finite bounds"))
	var builder := Builder.new()
	builder.box(Vector3.ZERO,Vector3.ONE,0,0,Color.WHITE)
	assert(Validator.validate(builder.mesh(),2).is_empty() and builder.validation_errors.is_empty())
	var good: Dictionary = builder.surfaces.duplicate(true)
	builder.surfaces[0].v[0] = Vector3(NAN,0,0)
	assert(builder.mesh().get_surface_count()==0 and not builder.validation_errors.is_empty())
	builder.surfaces = good
	assert(builder.mesh().get_surface_count()>0 and builder.validation_errors.is_empty(),"Builder diagnostics did not reset")
	# Real grouped Node3D assets: visibility is independent from their mesh resources.
	var plant := Node3D.new()
	root.add_child(plant)
	for organ in Organs.ORGANS:
		var node := MeshInstance3D.new()
		node.name = organ
		node.mesh = box
		plant.add_child(node)
	assert(Organs.apply(plant,"seed",true,false).is_empty())
	for child in plant.get_children(): assert(not child.visible)
	assert(Organs.apply(plant,"vegetative",true,false).is_empty())
	assert(plant.get_node("Stems").visible and plant.get_node("Leaves").visible)
	assert(not plant.get_node("Flowers").visible and not plant.get_node("Fruit").visible)
	Organs.apply(plant,"flowering",true,false,{"visibility":{"Fruit":true}})
	assert(plant.get_node("Flowers").visible and plant.get_node("Fruit").visible)
	Organs.apply(plant,"fruiting",true,true)
	assert(not plant.get_node("Leaves").visible and not plant.get_node("Flowers").visible and plant.get_node("Fruit").visible)
	Organs.apply(plant,"fruiting",false,true,{"visibility":{"Fruit":false}})
	assert(plant.get_node("Leaves").visible and not plant.get_node("Fruit").visible)
	var before := []
	for child in plant.get_children(): before.append(child.visible)
	assert(not Organs.apply(plant,"Mature plant",true,false).is_empty())
	assert(not Organs.apply(plant,"seed",true,false,{"bindings":{"Leaves":"../Leaves"}}).is_empty())
	assert(not Organs.apply(plant,"seed",true,false,{"visibility":{"Leaves":"no"}}).is_empty())
	assert(not Organs.apply(plant,"seed",true,false,{"bindings":{"Leaves":"Stems"}}).is_empty())
	for index in plant.get_child_count(): assert(plant.get_child(index).visible==before[index])
	var geometry := Node3D.new()
	geometry.name = "Geometry"
	plant.add_child(geometry)
	plant.get_node("Leaves").reparent(geometry)
	assert(Organs.apply(plant,"seed",true,false,{"bindings":{"Leaves":"Geometry/Leaves"}}).is_empty())
	assert(not geometry.get_node("Leaves").visible)
	assert(plant.get_node("Stems").mesh==box)
	assert(not Organs.apply(null,"seed",true,false).is_empty())
	plant.free()
	# Existing batched models have no assumed organ groups and remain intact.
	var legacy := Art.instance("sunflower")
	root.add_child(legacy)
	assert(Organs.apply(legacy,"seed",true,true).is_empty())
	assert(legacy.get_node("NearDetail").visible)
	assert(Art.last_generation_errors.is_empty())
	legacy.free()
	# An invalid generated LOD never becomes a reusable library cache entry.
	var state := Art.WoodyArt.Data.state(Art.WoodyArt.Data.PROFILES.tree,Art.WoodyArt.Data.PROFILES.tree.days[4])
	state.height = Builder.MAX_RAW_EXTENT_M*3
	var cached_count := Art.cache.size()
	assert(Art.meshes("tree@growing",4,Color.WHITE,state).is_empty())
	assert(not Art.last_generation_errors.is_empty() and Art.cache.size()==cached_count)
	assert(not Art.meshes("sunflower").is_empty() and Art.last_generation_errors.is_empty())
	print("PASS organ phases/overrides/bindings/atomic visibility and finite mesh/surface/index/extent validation with builder integration")
	quit()
