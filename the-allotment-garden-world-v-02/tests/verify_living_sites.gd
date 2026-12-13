extends SceneTree
const Store := preload("res://features/market/market_store.gd")

func _initialize() -> void:
	call_deferred("verify")

func verify() -> void:
	assert(not Store.Profiles.new().create("Growing sites").is_empty())
	var world = load("res://main.tscn").instantiate()
	root.add_child(world)
	await process_frame
	var session = world.market_garden
	var menu = world.plant_actions
	assert(session.starter_roots.garden.get_child_count()==39)
	for i in [0,1,36,37]:
		var plant = session.starter_roots.garden.get_child(i)
		world.camera.position = plant.global_position+Vector3(0,2,1)
		world.camera.look_at(plant.global_position)
		assert(menu.pick(world.camera.unproject_position(plant.global_position)))
		assert(menu.selected.uid==plant.get_meta("placement_record").uid)
		menu.apply_care(false)
		assert(menu.selected.moisture==100)
	for pair in [["planter",Vector2(4,55)],["basil",Vector2(4,55)],["basil",session.glasshouse],["basil",Vector2(7,55)]]:
		assert(session.begin(pair[0],"garden"))
		assert(session.place_at(pair[1]))
		session.finish()
		if pair[0]=="planter":
			session.item_id = "basil"
			var rim := Vector3(4,.37+session.terrain.sample_height(pair[1]),55)
			world.camera.position = rim+Vector3(0,2,3)
			world.camera.look_at(rim)
			assert(session.soil_cursor(world.camera.unproject_position(rim),null)==pair[1])
	var latest := Store.new()
	assert(not latest.retrieve(4))
	assert(latest.data.placed[5].has("pot"))
	assert(latest.data.placed[6].indoor)
	for i in [5,6,7]:
		var record: Dictionary = latest.data.placed[i]
		record.growth.started_at -= 15*86400
		assert(latest.harvest(i))
	session.reload_items()
	assert(session.starter_roots.garden.get_child_count()==39)
	assert(Store.new().data.harvest_stock.basil==9)
	assert(Store.new().root_basil_cutting())
	assert(Store.new().data.harvest_stock.basil==8 and Store.new().count("basil@seedling")==1)
	for i in [1,2,3]:
		var plant = session.roots.garden.get_child(i)
		world.camera.position = plant.global_position+Vector3(0,2,1)
		world.camera.look_at(plant.global_position)
		assert(menu.pick(world.camera.unproject_position(plant.global_position)))
		assert(menu.selected.uid==plant.get_meta("placement_record").uid)
		menu.apply_care(false)
		assert(Store.new().data.placed[4+i].moisture==100)
	world.free()
	print("PASS living sites")
	quit()
