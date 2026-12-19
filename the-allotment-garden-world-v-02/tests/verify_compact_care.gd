extends SceneTree
const Store:=preload("res://features/market/market_store.gd")
const Status:=preload("res://features/market/care/status.gd")
var world
var menu
var placed_uid: String
func _initialize() -> void: call_deferred("verify")
func select_model(model: Node3D) -> void:
	world.camera.position=model.global_position+Vector3(0,2,1)
	world.camera.look_at(model.global_position)
	world.camera.force_update_transform()
	assert(menu.pick(world.camera.unproject_position(model.global_position)))
	assert(menu.selected.uid==model.get_meta("placement_record").uid)
	assert(menu.visible and not menu.details.visible)
	assert(menu.icons.size()>=3 and menu.icons.size()<=4)
	for icon in menu.icons.values():
		assert(icon.size==Vector2(52,52))
		assert(icon.accessibility_name==icon.word)
		assert(icon.mouse_filter==Control.MOUSE_FILTER_STOP)
		assert(menu.get_viewport_rect().encloses(icon.get_global_rect()))
func verify() -> void:
	if "--care-restart-read" in OS.get_cmdline_user_args():
		await restart()
		return
	assert(not Store.Profiles.new().create("Care fixture").is_empty())
	# All presentation states use explicit verified classification fixtures, not
	# invented botanical moisture thresholds. Current runtime estimates are neutral.
	for state in ["dry","approaching","adequate","too_wet","unknown"]:
		var classified:=Status.water({"water_band_verified":true,"water_band":state})
		assert(classified.state==state and not classified.mark.is_empty())
		assert(classified.enabled==(state!="too_wet"))
		assert(Status.water({"water_band":state,"moisture":100}).state=="unknown")
	assert(Status.harvest(true).state=="ready")
	world=load("res://main.tscn").instantiate()
	root.add_child(world)
	await process_frame
	world.set_process(false)
	menu=world.plant_actions
	var garden=world.market_garden
	# Actual ground, raised beds and greenhouse starter plants retain stable IDs.
	for i in [0,1,36,37]:
		select_model(garden.starter_roots.garden.get_child(i))
		assert(menu.icons.water.status.state=="unknown")
		assert(not menu.icons.has("harvest"),"Unready/unsupported harvest stays hidden")
		menu.icons.water.grab_focus()
		assert(menu.hover_label.text=="Water")
		var walking_before: bool=world.walking_mode
		var tab:=InputEventKey.new()
		tab.keycode=KEY_TAB; tab.pressed=true
		root.push_input(tab,true)
		assert(world.walking_mode==walking_before,"Tab must navigate the menu, not toggle the walking camera")
		assert(root.gui_get_focus_owner()==menu.icons.inspect)
		tab.pressed=false
		root.push_input(tab,true)
		var position_before: Vector3=world.player.position
		world.player.use_requested_direction=true
		world.player.requested_direction=Vector2(1,0)
		world.player._physics_process(.05)
		assert(absf(world.player.position.x-position_before.x)<.01,"Menu navigation cannot move the gardener")
		world.player.use_requested_direction=false
		menu.icons.water.pressed.emit()
		assert(menu.selected.moisture==100 and menu.selected.has("last_watered_at"))
		menu.icons.inspect.pressed.emit()
		assert(menu.details.visible)
		assert("estimate" in menu.column.get_child(0).text)
		menu.display()
		menu.confirm_return()
		assert(menu.details.visible and "Return this plant" in menu.column.get_child(0).text)
		menu.column.get_child(1).pressed.emit()
		assert(not menu.details.visible,"Cancel retains plant and returns to icons")
	# A mature pot plant exercises actual harvest readiness, action and saved deltas.
	for pair in [["planter",Vector2(4,55)],["basil",Vector2(4,55)]]:
		assert(garden.begin(pair[0],"garden"))
		assert(garden.place_at(pair[1]))
		garden.finish()
	var latest:=Store.new()
	placed_uid=latest.data.placed[-1].uid
	latest.data.placed[-1].growth.started_at-=15*86400
	assert(latest._commit(latest.data))
	garden.reload_items()
	var model=garden.roots.garden.get_child(garden.roots.garden.get_child_count()-1)
	select_model(model)
	assert(menu.selected.uid==placed_uid)
	assert(menu.icons.has("harvest") and menu.icons.harvest.status.state=="ready")
	latest=Store.new()
	latest.data["harvest_stock"]={"basil":999}
	assert(latest._commit(latest.data))
	menu._process(.6)
	assert(not menu.icons.has("harvest"),"A full stock stack cannot show actionable green harvest")
	latest=Store.new()
	latest.data.harvest_stock.basil=0
	assert(latest._commit(latest.data))
	menu._process(.6)
	assert(menu.icons.has("harvest"))
	# Verify actual GUI event consumption, not just direct function invocation.
	var press:=InputEventMouseButton.new()
	press.button_index=MOUSE_BUTTON_LEFT; press.pressed=true
	press.position=menu.icons.harvest.get_global_rect().get_center()
	var motion:=InputEventMouseMotion.new()
	motion.position=press.position
	await process_frame
	root.push_input(motion,true)
	root.push_input(press,true)
	var release:=press.duplicate()
	release.pressed=false
	root.push_input(release,true)
	await process_frame
	assert(Store.new().data.get("harvest_stock",{}).get("basil",0)==3)
	assert(not menu.icons.has("harvest"),"Harvest readiness refreshes immediately")
	assert(world.player.pending_ray.is_empty(),"Clicking a care icon cannot issue a ground walk")
	menu.reduced_motion=true
	var child_count: int=model.get_child_count()
	menu.water_drops()
	assert(model.get_child_count()==child_count)
	var escape:=InputEventKey.new()
	escape.keycode=KEY_ESCAPE; escape.pressed=true
	menu._input(escape)
	assert(not menu.visible)
	select_model(model)
	var outside:=InputEventMouseButton.new()
	outside.button_index=MOUSE_BUTTON_LEFT; outside.pressed=true; outside.position=Vector2(20,20)
	menu._input(outside)
	assert(not menu.visible)
	# A stale selection reads the current store, preserving unrelated edits.
	select_model(model)
	assert(Store.new().favorite("rose"))
	menu.apply_care(false)
	assert("rose" in Store.new().data.favorites)
	assert(menu.selected.moisture==100)
	menu.transplant()
	assert(garden.active and garden.moving_uid==placed_uid)
	assert(not menu.visible)
	garden.finish()
	assert(world.local_vault.save())
	var expected:=FileAccess.open("user://care_expected.json",FileAccess.WRITE)
	expected.store_string(JSON.stringify({"uid":placed_uid,"watered":menu.selected.last_watered_at})); expected.close()
	world.free()
	print("PASS compact care: actual ground/bed/pot/greenhouse selection; icons, focus/accessibility, GUI harvest, save actions, details/return cancel, outside/Escape, no walking, neutral estimates, status fixtures and reduced motion")
	quit()
func restart() -> void:
	var expected: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("user://care_expected.json"))
	var latest:=Store.new()
	var found:=false
	for record in latest.data.placed:
		if record.get("uid","")!=expected.uid: continue
		assert(record.moisture==100 and record.last_watered_at==expected.watered)
		assert(record.has("last_harvested_at"))
		found=true
	assert(found and latest.data.harvest_stock.basil==3)
	assert("rose" in latest.data.favorites)
	print("PASS compact care separate-process restart: selected plant water/harvest and unrelated favorites preserved")
	quit()
