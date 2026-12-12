extends SceneTree

func _initialize() -> void:
	call_deferred("verify")

func verify() -> void:
	var world = load("res://main.tscn").instantiate()
	root.add_child(world)
	await process_frame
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
