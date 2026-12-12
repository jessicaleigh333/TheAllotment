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
	print("Eden checks passed")
	quit()
