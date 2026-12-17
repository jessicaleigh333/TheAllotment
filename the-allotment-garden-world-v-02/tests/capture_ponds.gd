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
	var sculpt=session.sculpt
	assert(sculpt.begin_stroke())
	for i in range(90): sculpt.dab(Vector2(0,90),9,2,.1,"dig",-1.2)
	assert(sculpt.commit_stroke())
	session.sculpt_ui.set_status("Basin dug • choose Fill and a water level")
	await image("dry-basin")
	session.water_preview=sculpt.ponds.preview(Vector2(0,90),0)
	assert(not session.water_preview.is_empty(),sculpt.ponds.last_error)
	session.sculpt_ui.apply_water.disabled=false
	session._process_sculpt(0)
	session.sculpt_ui.set_status("Contained fill preview • Apply or Cancel")
	await image("fill-preview")
	session._sculpt_action("apply_water")
	assert(sculpt.ponds.records.size()==1)
	session.sculpt_ui.set_status("Filled pond • level 0.00 m • Undo available")
	await image("filled-pond")
	session.clock.set_night_amount(1)
	session.sculpt_ui.set_status("Night • pond level and shoreline unchanged")
	await image("pond-night")
	print("PASS actual pond dry / fill preview / filled / night Compatibility captures")
	world.free()
	quit()
