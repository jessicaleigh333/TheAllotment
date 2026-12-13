extends SceneTree
const Resolver := preload("res://assets/garden_art/procedural_growth_stage.gd")
const Art := preload("res://assets/garden_art/garden_library.gd")
const Woody := preload("res://features/market/woody_growth.gd")
const Growth := preload("res://features/market/plant_growth.gd")

func triangles(mesh: ArrayMesh) -> int:
	var count := 0
	for surface in mesh.get_surface_count(): count += mesh.surface_get_array_index_len(surface)/3
	return count

func _initialize() -> void:
	call_deferred("verify")

func verify() -> void:
	# Already-resolved seedling dimensions must never be multiplied by maturity again.
	var seedling := Resolver.resolve(.02,.4,.22,10,true,false)
	assert(seedling.height_m==.4 and seedling.spread_m==.22)
	var half := Resolver.resolve(.5,2,1,10,true,false)
	assert(half.branch_count==4 and half.foliage_fraction==1)
	assert(Resolver.resolve(.5,2,1,10,true,false,{"branch_exponent":1.0}).branch_count==5)
	assert(is_equal_approx(Resolver.resolve(.2,2,1,10,true,false).foliage_fraction,.5))
	assert(Resolver.resolve(.2,2,1,10,true,false,{"foliage_start":.3,"foliage_full":.8}).foliage_fraction==0)
	assert(Resolver.resolve(2,2,1,10,true,false).branch_count==10)
	assert(Resolver.resolve(-1,-2,-3,-10,true,false).branch_count==0)
	assert(Resolver.resolve(-1,-2,-3,-10,true,false).height_m==0)
	assert(Resolver.resolve(1,2,1,10,true,true).foliage_fraction==0)
	assert(Resolver.resolve(1,2,1,10,false,true).foliage_fraction==1)
	assert(Resolver.resolve(1,2,1,10,true,false,{"leaf_retention":.35}).foliage_fraction==.35)
	assert(Resolver.resolve(1,2,1,10,true,false,{"leaf_retention":2}).foliage_fraction==1)
	for values in [[NAN,1,1],[INF,1,1],[1,NAN,1],[1,-INF,1],[1,1,INF]]:
		assert(Resolver.resolve(values[0],values[1],values[2],10,true,false).is_empty())
	for settings in [{"branch_exponent":NAN},{"branch_exponent":0},{"branch_exponent":"fast"},{"foliage_full":0},{"foliage_start":.8,"foliage_full":.4},{"leaf_retention":INF}]:
		assert(Resolver.resolve(.5,1,1,10,true,false,settings).is_empty())
	assert(Resolver.resolve(1,1,1,Resolver.MAX_BRANCH_COUNT+1,true,false).is_empty())
	assert(Woody.PROFILES.size()==Art.WoodyArt.VISUAL_PROFILES.size())
	for id in Woody.PROFILES:
		var profile: Dictionary = Woody.PROFILES[id]
		for stage in 5:
			var state := Woody.state(profile,profile.days[stage])
			var original := JSON.stringify(state)
			var visual := Art.WoodyArt.appearance(id,stage,state)
			assert(visual.height_m==state.height and visual.spread_m==state.width)
			if stage>=2: assert(visual.branch_count==[0,0,3,6,10][stage])
			assert(JSON.stringify(state)==original,"Rendering mutated simulation state")
			var meshes := Art.meshes(id+"@growing",stage,Color.WHITE,state)
			assert(meshes.size()==3 and meshes==Art.meshes(id+"@growing",stage,Color.WHITE,state))
		var summer := Woody.state(profile,profile.days[4])
		var winter := summer.duplicate(true)
		winter.dormant = true
		var summer_meshes := Art.meshes(id+"@growing",4,Color.WHITE,summer)
		var winter_meshes := Art.meshes(id+"@growing",4,Color.WHITE,winter)
		if id=="tree":
			for lod in 3:
				assert(triangles(winter_meshes[lod])>0,"Dormancy removed the woody skeleton")
				assert(triangles(winter_meshes[lod])<triangles(summer_meshes[lod]),"Dormancy reused leafy cache geometry")
			var partial := summer.duplicate(true)
			partial.leaf_retention = .5
			var partial_mesh := Art.meshes(id+"@growing",4,Color.WHITE,partial)[0]
			assert(triangles(partial_mesh)>triangles(winter_meshes[0]) and triangles(partial_mesh)<triangles(summer_meshes[0]))
		else:
			assert(summer_meshes==winter_meshes,"Dormancy alone stripped an evergreen")
	# Inter-stage layout follows supplied real age; the resolver never starts its own clock.
	var oak: Dictionary = Woody.PROFILES.tree
	var seed_start := Woody.state(oak,0)
	var seed_later := Woody.state(oak,oak.days[1]*.5)
	assert(Art.meshes("tree@growing",0,Color.WHITE,seed_start)==Art.meshes("tree@growing",0,Color.WHITE,seed_later),"Unchanged seeds regenerated cached geometry")
	var middle := Woody.state(oak,(oak.days[2]+oak.days[3])*.5)
	assert(Art.WoodyArt.appearance("tree",middle.stage,middle).branch_count>3)
	var invalid := middle.duplicate(true)
	invalid.height = NAN
	assert(Art.meshes("tree@growing",2,Color.WHITE,invalid).is_empty())
	var record := {"id":"tree@seed","growth":Growth.new_record("tree@seed",1000.0)}
	var saved := JSON.stringify(record)
	Art.WoodyArt.appearance("tree",middle.stage,middle)
	assert(JSON.stringify(record)==saved)
	var model = load("res://features/market/item_model.tscn").instantiate()
	model.item_id = "tree"
	model.growth_age_days = oak.days[4]
	root.add_child(model)
	var live_state := JSON.stringify(model.current_growth_state)
	model.foliage_context = {"dormant":true}
	model.rebuild(model.growth_age_days)
	assert(JSON.stringify(model.current_growth_state)==live_state)
	assert(is_equal_approx(model.mesh_bounds().size.y,oak.height))
	assert(not model.current_growth_state.has("dormant"))
	model.free()
	var gallery = load("res://staging/woody_growth_showcase.tscn").instantiate()
	root.add_child(gallery)
	gallery.dormant_choice.button_pressed = true
	assert(gallery.specimen.foliage_context.dormant)
	gallery.leaf_retention.value = .5
	assert(gallery.specimen.foliage_context.leaf_retention==.5)
	assert(gallery.specimen.current_stage==3)
	gallery.free()
	print("PASS appearance resolver: finite inputs, configurable artistic curves, authoritative dimensions, all woody stages/LODs, dormant/evergreen/partial foliage caches and unchanged save/age state")
	quit()
