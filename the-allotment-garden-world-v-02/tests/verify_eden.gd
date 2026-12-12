extends SceneTree

func _initialize() -> void:
	call_deferred("verify")

func verify() -> void:
	var world = load("res://main.tscn").instantiate()
	root.add_child(world)
	await process_frame
	for tick in 12: await physics_frame
	var player = world.player
	var start: Vector3 = player.position
	var goal := start + Vector3.RIGHT * 1.5
	player.walk_to_screen(world.camera,world.camera.unproject_position(goal),true)
	for tick in 65: await physics_frame
	assert(player.position.distance_to(goal) < .2)
	assert(player.click_target == null)
	var session = world.market_garden
	assert(session.begin("sunflower@seed"))
	var point := Vector2(4.5,12)
	assert(session.place_at(point))
	assert(not session.allowed("sunflower",point+Vector2(.1,0)))
	assert(session.allowed("sunflower",point+Vector2(.2,0)))
	assert(not session.allowed("bench",point+Vector2(.2,0)))
	assert(not session.allowed("sunflower",Vector2(0,29)))
	session.finish()
	var model = session.roots.courtyard.get_child(0)
	world.camera.position = model.global_position + Vector3(0,2,3)
	world.camera.look_at(model.global_position)
	var actions = world.plant_actions
	assert(actions.pick(world.camera.unproject_position(model.global_position)))
	var store = session.Store.new()
	assert(store.favorite("rose"))
	actions.column.get_child(1).pressed.emit()
	store = session.Store.new()
	assert(store.data.placed[0].has("last_watered_at"))
	assert("rose" in store.data.favorites)
	assert(store.retrieve(0))
	assert(store.place("basil",point,0,"courtyard"))
	actions.apply_care(false)
	assert(not session.Store.new().data.placed[0].has("last_watered_at"))
	print("Eden checks passed")
	quit()
