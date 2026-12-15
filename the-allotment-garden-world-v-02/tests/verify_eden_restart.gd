extends SceneTree
## Run twice with the same isolated HOME, first -- write, then -- read.
const Profiles := preload("res://features/profiles/local_profiles.gd")

func _initialize() -> void:
	call_deferred("verify")

func verify() -> void:
	var profiles := Profiles.new()
	var writing := OS.get_cmdline_user_args() == PackedStringArray(["write"])
	if writing:
		assert(DirAccess.get_files_at("user://").is_empty() and profiles.read().profiles.is_empty())
		assert(not profiles.create("Eden restart fixture").is_empty())
	else:
		assert(OS.get_cmdline_user_args() == PackedStringArray(["read"]))
		assert(profiles.read().profiles[0].name == "Eden restart fixture")
		assert(profiles.read().active == profiles.read().profiles[0].id)
	var world = load("res://main.tscn").instantiate()
	root.add_child(world)
	await process_frame
	var session = world.market_garden
	if writing:
		assert(session.Store.new().buy("sunflower@seed"))
		assert(session.begin("sunflower@seed"))
		assert(session.place_at(Vector2(4.5,12)))
		session.finish()
		world.plant_actions.selected = session.store.data.placed[0]
		world.plant_actions.apply_care(false)
		var wheel := InputEventMouseButton.new()
		wheel.button_index = MOUSE_BUTTON_WHEEL_UP
		wheel.pressed = true
		for i in 12: world._unhandled_input(wheel)
		assert(world.local_vault.save())
	else:
		assert(world.distance == 2.0)
		assert(session.roots.courtyard.get_child_count() == 1)
		var plant: Dictionary = session.store.data.placed[0]
		assert(plant.id == "sunflower@seed" and plant.last_watered_at > 0)
	print("Eden restart passed ",OS.get_cmdline_user_args())
	quit()
