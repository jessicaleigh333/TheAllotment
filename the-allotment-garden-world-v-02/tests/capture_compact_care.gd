extends SceneTree
var world
var menu
func _initialize() -> void: call_deferred("capture")
func image(name: String) -> void:
	for i in range(4): await process_frame
	await RenderingServer.frame_post_draw
	var output:=OS.get_environment("CARE_EVIDENCE_DIR")
	assert(not output.is_empty())
	DirAccess.make_dir_recursive_absolute(output)
	assert(root.get_texture().get_image().save_png(output.path_join(name+".png"))==OK)
func capture() -> void:
	root.size=Vector2i(1920,1080)
	var Store=load("res://features/market/market_store.gd")
	assert(not Store.Profiles.new().create("Care visual fixture").is_empty())
	world=load("res://main.tscn").instantiate()
	root.add_child(world)
	await process_frame
	world.set_process(false)
	menu=world.plant_actions
	for child in world.get_node("ExplorationControls").get_children():
		if child!=menu and child is CanvasItem: child.hide()
	world.get_node("GameHUD").hide()
	var placement=world.market_garden
	assert(placement.begin("basil","garden"))
	assert(placement.place_at(Vector2(7,55)))
	placement.finish()
	var store=Store.new()
	store.data.placed[-1].growth.started_at-=15*86400
	assert(store._commit(store.data))
	placement.reload_items()
	var model=placement.roots.garden.get_child(0)
	world.camera.position=model.global_position+Vector3(1.5,1.6,2.5)
	world.camera.look_at(model.global_position+Vector3.UP*.2)
	world.camera.force_update_transform()
	world.garden_lighting.set_night_amount(0)
	assert(menu.pick(world.camera.unproject_position(model.global_position)))
	assert(menu.icons.has("harvest"))
	menu.icons.harvest.grab_focus()
	await image("care-harvest")
	menu.icons.water.grab_focus()
	await image("care-water-estimate")
	menu.expanded()
	await image("care-inspect")
	menu.display()
	world.garden_lighting.set_night_amount(1)
	menu.icons.harvest.grab_focus()
	await image("care-night")
	world.garden_lighting.set_night_amount(0)
	root.size=Vector2i(960,540)
	await process_frame
	menu.display()
	menu.icons.inspect.grab_focus()
	await image("care-compact")
	print("PASS actual compact care harvest / neutral water / Inspect / night / compact viewport captures")
	world.free()
	quit()
