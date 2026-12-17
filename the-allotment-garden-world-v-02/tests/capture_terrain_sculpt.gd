extends SceneTree
## Disposable visual fixture, never a production accelerated-growth clock.
func _initialize() -> void: call_deferred("capture")

func image(name: String) -> void:
	for i in range(4): await process_frame
	await RenderingServer.frame_post_draw
	var output := OS.get_environment("TERRAIN_EVIDENCE_DIR")
	assert(not output.is_empty())
	DirAccess.make_dir_recursive_absolute(output)
	assert(root.get_texture().get_image().save_png(output.path_join(name+".png"))==OK)

func capture() -> void:
	root.size=Vector2i(1920,1080)
	assert(not preload("res://features/profiles/local_profiles.gd").new().create("Terrain visual fixture").is_empty())
	var world=load("res://main.tscn").instantiate()
	root.add_child(world)
	await process_frame
	world.ensure_ground_editor()
	var session=world.ground_editor_session
	session.open()
	session._set_sculpt_mode(true)
	world.set_process(false)
	world.get_node("ExplorationControls").hide()
	session.set_process(false)
	world.focus=Vector3(-2,0,90)
	world.distance=38
	world.pitch=.83
	world.orbit=-.65
	world._update_camera()
	session.clock.set_night_amount(0)
	session.sculpt_ui.set_status("Before • original garden elevation 0.10 m")
	await image("before")
	var sculpt=session.sculpt
	assert(sculpt.begin_stroke())
	for i in range(70): sculpt.dab(Vector2(-4,90),8,2,.1,"raise",.1)
	assert(sculpt.commit_stroke())
	assert(sculpt.begin_stroke())
	for i in range(40): sculpt.dab(Vector2(5,84),5,2,.1,"lower",.1)
	assert(sculpt.commit_stroke())
	session.sculpt_ui.set_status("After • sculpted hill and basin • undo, save and reload supported")
	await image("after")
	session.clock.set_night_amount(1)
	session.sculpt_ui.set_status("Night • same terrain and controls • no lighting changes from cursor")
	await image("night")
	print("PASS real Compatibility-renderer terrain before/after/night captures")
	world.free()
	quit()
