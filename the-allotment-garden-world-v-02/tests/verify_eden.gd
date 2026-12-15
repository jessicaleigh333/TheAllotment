extends SceneTree

func _initialize() -> void:
	call_deferred("verify")

func verify() -> void:
	if FileAccess.file_exists("user://profiles/index.json") or FileAccess.file_exists("user://market.json"):
		push_error("Run with an empty user data directory")
		quit(1)
		return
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
	assert(session.Store.new().buy("sunflower@seed"))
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
	var original: Dictionary = store.data.placed[0]
	actions.transplant()
	assert(session.active and session.moving_uid == original.uid)
	assert(not session.place_at(Vector2(0,29)))
	assert(session.place_at(point+Vector2(.1,0)))
	session.undo_button.pressed.emit()
	assert(is_equal_approx(session.Store.new().data.placed[0].x,point.x))
	session.redo_button.pressed.emit()
	session.finish()
	store = session.Store.new()
	var moved: Dictionary = store.data.placed[0]
	assert(is_equal_approx(moved.x,point.x+.1))
	assert(moved.growth == original.growth and moved.uid == original.uid)
	assert(moved.last_watered_at == original.last_watered_at)
	session.reload_items()
	model = session.roots.courtyard.get_child(0)
	world.camera.position = model.global_position + Vector3(0,2,3)
	world.camera.look_at(model.global_position)
	assert(actions.pick(world.camera.unproject_position(model.global_position)))
	assert("no record" not in actions.message.text)
	actions.inspect()
	assert(actions.column.get_child(1) is SubViewportContainer)
	actions.confirm_return()
	assert(session.Store.new().data.placed.size() == 1)
	actions.return_plant()
	store = session.Store.new()
	assert(store.data.placed.is_empty())
	assert(store.place("basil",point,0,"courtyard"))
	actions.apply_care(false)
	assert(not session.Store.new().data.placed[0].has("last_watered_at"))
	print("Eden checks passed")
	quit()
