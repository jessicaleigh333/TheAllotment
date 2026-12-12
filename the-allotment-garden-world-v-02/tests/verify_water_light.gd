extends SceneTree
func _initialize() -> void:
	call_deferred("verify")

func verify() -> void:
	assert(not preload("res://features/profiles/local_profiles.gd").new().create("Water effects").is_empty())
	var world = load("res://main.tscn").instantiate()
	root.add_child(world)
	await process_frame
	var session = world.market_garden
	for id in ["lantern","fountain"]:
		assert(session.begin(id,"garden"))
		assert(session.place_at(Vector2(4 if id=="lantern" else 8,55)))
		session.finish()
	session.reload_items()
	var lamp = session.roots.garden.get_child(0).get_node("EnchantedGlow").lamp
	var water = session.roots.garden.get_child(1).get_node("Geometry/WaterEffect")
	world.set_walking_mode(false)
	world.focus = water.global_position
	world.distance = 6
	world._update_camera()
	world.camera.global_position = lamp.global_position+Vector3.UP*3
	world.garden_lighting.set_night_amount(1)
	world.garden_lighting.update_decor_lights()
	assert(lamp.visible and lamp.light_energy>1)
	var before: Vector3 = water.rings[0].scale
	var energy: float = lamp.light_energy
	await create_timer(.18).timeout
	assert(water.visible and water.rings[0].scale!=before and water.audio.playing)
	assert(energy!=lamp.light_energy)
	world.garden_lighting.set_night_amount(0)
	assert(not lamp.visible)
	world.free()
	print("PASS night lamp, flicker, moving ripples, audio and daylight")
	quit()
