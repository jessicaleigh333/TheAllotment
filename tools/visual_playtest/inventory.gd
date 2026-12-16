extends "scenes.gd"
## Audit-only orchestration. Never installed into the gameplay project.
var entries := {}
var groups := {}
var audit_source := "primary"

func frames(count: int = 2) -> void:
	for frame in count: await process_frame
	await RenderingServer.frame_post_draw

func take(suffix: String, notes: String = "") -> void:
	var id := "AL-"+suffix
	if not entries.has(id):
		await frames(1)
		return
	var row: Dictionary = entries[id]
	await snap(id,row.title,row.access,row.status,notes)

func press(node: Node, text: String) -> void:
	for control in node.find_children("*","Button",true,false):
		if control.text==text and control.is_visible_in_tree():
			control.pressed.emit()
			return
	assert(false,"Missing visible button: "+text)

func scroll_to(control: Control) -> void:
	var parent = control.get_parent()
	while parent!=null:
		if parent is ScrollContainer:
			parent.ensure_control_visible(control)
			await frames()
			return
		parent = parent.get_parent()

func dropdown(control: OptionButton, suffix: String) -> void:
	await scroll_to(control)
	control.show_popup()
	await take(suffix)
	control.get_popup().hide()
	await frames(2)

func new_world(path: String = "res://main.tscn") -> void:
	world = mount(path)
	await frames(3)
	hud = world.get_node("GameHUD")
	world.get_node("GardenWeather").set_simulation_time(int(Time.get_unix_time_from_datetime_string("2026-06-15T12:00:00")))
	world.garden_lighting.set_night_amount(0)
	var effects = prop(world,"weather_effects")
	if effects!=null: effects.set_preview("Clear")
	pose(Vector3(0,.5,13),12,.18,.1)

func end_world() -> void:
	world.free()
	world = null
	hud = null
	await frames(3)

func starting() -> void:
	var title = mount("res://features/title/title_screen.tscn")
	await take("01-001")
	title._open_profiles(false)
	await take("01-002")
	title._open_profiles(true)
	await take("01-003")
	press(title.profile_panel,"Enter garden")
	await take("01-004")
	assert(not Profiles.new().create("Visual Playtest").is_empty())
	title.find_child("ProfileName",true,false).text = "Visual Playtest"
	press(title.profile_panel,"Enter garden")
	await take("01-005")
	title._open_profiles(false)
	await take("01-006")
	await dropdown(title.find_child("SavedProfiles",true,false),"01-007")
	title.profile_panel.free()
	title.settings.show()
	await take("01-010")
	for field in [["Season","01-011"],["Time","01-012"],["Hemisphere","01-013"]]:
		await dropdown(title.settings.get_node("Options/"+field[0]),field[1])
	title.settings.hide()
	for i in 4:
		title.settings.get_node("Options/Season").select(i+1)
		title._choose_calendar(i+1,"Season")
		title.settings.get_node("Options/Time").select(1)
		title._choose_calendar(1,"Time")
		await take("01-%03d" % (14+i))
	title.settings.get_node("Options/Time").select(2)
	title._choose_calendar(2,"Time")
	await take("01-018")
	title.settings.show()
	title.settings.get_node("Options/Motion").button_pressed = true
	title.settings.get_node("Options/Mute").button_pressed = true
	await take("01-019")
	title.free()
	await frames(3)
	var welcome = load("res://features/onboarding/welcome.tscn").instantiate()
	welcome.open_garden_on_request = false
	root.add_child(welcome)
	await take("01-030")
	welcome.show_step(1)
	await take("01-031")
	welcome.terms_check.button_pressed = true
	await take("01-032")
	welcome.show_step(2)
	await take("01-033")
	welcome.join_neighborhood()
	await take("01-034")
	welcome.code_input.text = "NOT-A-GARDEN"
	welcome.join_neighborhood()
	await take("01-035")
	welcome.free()
	await frames(3)
	var avatar = mount("res://features/avatar/screen.tscn")
	for i in 3:
		avatar.find_children("*","OptionButton",true,false)[0].select(i)
		avatar.apply_preset(i)
		await take("01-%03d" % (40+i))
	await dropdown(avatar.controls.hair_style,"01-043")
	await dropdown(avatar.controls.outfit_style,"01-044")
	await scroll_to(avatar.controls.skin_color)
	await take("01-045")
	await scroll_to(avatar.controls.flower_color)
	await take("01-052")
	avatar.controls.skin_color.get_popup().popup_centered()
	await take("01-046")
	avatar.controls.skin_color.get_popup().hide()
	await scroll_to(avatar.controls.height)
	await take("01-053")
	await scroll_to(avatar.controls.eye_spacing)
	await take("01-047")
	await scroll_to(avatar.status)
	await take("01-048")
	press(avatar,"Save and use this look")
	await take("01-049")
	press(avatar,"Idle / walking preview")
	await create_timer(.25).timeout
	await take("01-050")
	avatar.character.rotation.y = PI
	await take("01-051","Character rotated for rear inspection; existing turntable also supports rotation.")
	avatar.free()
	await frames(3)

func environment() -> void:
	await new_world()
	pose(Vector3.ZERO,420,1.3,.15)
	await take("02-001")
	world.set_walking_mode(true)
	var start: Vector3 = world.player.global_position
	world.player.walk_to_screen(world.camera,world.camera.unproject_position(start+Vector3.RIGHT*1.5),true)
	for frame in 60: await physics_frame
	assert(world.player.global_position.distance_to(start)>.2)
	await take("02-002","Actual click-to-walk command moved the avatar; current walking camera.")
	pose(world.player.global_position+Vector3.UP,2,.1,.1)
	await take("02-003")
	pose(Vector3(0,.5,13),34,.8,.1)
	await take("02-004")
	pose(Vector3(0,.5,58),42,.82,.18)
	await take("02-005")
	pose(Vector3(0,.5,13),12,.18,.1)
	for item in [[0,"02-006"],[1,"02-007"],[.5,"02-008"],[.5,"02-009"]]:
		world.garden_lighting.set_night_amount(item[0])
		await take(item[1],"Manual day/night blend; sunrise and sunset share the existing lighting blend, without separate sky states.")
	world.garden_lighting.set_night_amount(0)
	var greenhouse = asset(world.get_node("Garden_01"),"greenhouse")
	assert(greenhouse!=null)
	pose(greenhouse.global_position+Vector3.UP*1.3,10,.3,.6)
	await take("02-010")
	pose(greenhouse.to_global(Vector3(0,1.35,.5)),1.2,.01,PI)
	await take("02-011","Interior camera inspection; no greenhouse traversal claim on primary build.")
	pose(world.player.global_position+Vector3.UP*.9,3,.04,.1)
	await take("02-012")
	pose(Vector3(0,.5,13),12,.18,.1)
	var effects = prop(world,"weather_effects")
	if effects!=null:
		for item in [["Rain & wind","02-013"],["Showers","02-014"],["Windy","02-015"]]:
			effects.set_preview(item[0])
			await create_timer(.6).timeout
			await take(item[1],"Existing visual weather preview override; not live observations.")
		effects.set_preview("Clear")
	else:
		for id in ["02-013","02-014","02-015"]: missing("AL-"+id,"Weather effects not present on selected game revision.")
	world.garden_lighting.set_night_amount(1)
	for control in world.find_children("*","Button",true,false):
		if control.text=="Lantern": control.button_pressed = true
	await take("02-016","Night lantern inspection; availability of player-light control recorded by image.")
	await end_world()

func guides() -> void:
	await new_world()
	await open_hud("help")
	await take("05-001")
	press(hud,"Growing Guide")
	await take("05-002")
	await open_hud("journal")
	await take("05-003")
	hud._close()
	var store := Store.new()
	assert(store.place("basil",Vector2(4,55),0))
	var fixture: Dictionary = store.data.duplicate(true)
	fixture.placed[-1].growth.started_at-=60*86400
	assert(store._commit(fixture) and store.water(store.data.placed.size()-1) and store.harvest(store.data.placed.size()-1))
	await open_hud("journal")
	await take("05-004")
	await open_hud("shop")
	var screen = hud.market_screen
	screen._set_mode("catalog")
	screen.category = "Plants"
	screen.selected = "basil"
	screen.refresh()
	await take("05-005")
	var plants := ["tree","cypress","shrub","hedge","sunflower","rose","lavender","hydrangea","cosmos","daisy","basil","climbing_rose","clematis","honeysuckle","ivy","wisteria"]
	for i in plants.size():
		screen._select(plants[i])
		await take("05-%03d" % (10+i))
	for i in 4:
		screen.shop_stage = [0,2,3,4][i]
		screen.stage_choice.select(i)
		screen.selected = Store.Catalog.stage_id("basil",screen.shop_stage)
		screen.refresh()
		await take("05-%03d" % (30+i))
	await end_world()

func staging() -> void:
	var scenes := ["ground_cover_demo","ground_cover_night","asset_staging","plant_scale_studio","garden_art_gallery","woody_growth_showcase","french_garden_showcase","roman_building_showcase","enchanted_garden_showcase","rustic_garden_showcase","woodland_gathering_showcase","climbing_vine_showcase","greenhouse_atrium_study"]
	for i in scenes.size():
		var wanted := entries.has("AL-06-%03d" % (30+i))
		if scenes[i]=="garden_art_gallery":
			for n in [54,55,65,66]: wanted = wanted or entries.has("AL-06-%03d" % n)
		if scenes[i]=="roman_building_showcase": wanted = wanted or entries.has("AL-06-056")
		if scenes[i]=="enchanted_garden_showcase": wanted = wanted or entries.has("AL-06-057") or entries.has("AL-06-058")
		if scenes[i]=="rustic_garden_showcase": wanted = wanted or entries.has("AL-06-059")
		if scenes[i]=="woodland_gathering_showcase": wanted = wanted or entries.has("AL-06-060")
		if scenes[i]=="climbing_vine_showcase":
			for n in range(61,65): wanted = wanted or entries.has("AL-06-%03d" % n)
		if scenes[i]=="woody_growth_showcase":
			for suffix in ["050","051","052"]: wanted = wanted or entries.has("AL-06-"+suffix)
		if not wanted: continue
		var node = mount("res://staging/"+scenes[i]+".tscn")
		await take("06-%03d" % (30+i))
		if scenes[i]=="woody_growth_showcase":
			node.dormant_choice.button_pressed = true
			await take("06-050")
			node.dormant_choice.button_pressed = false
			node.leaf_retention.value = .3
			await take("06-051")
			await dropdown(node.stage_choice,"06-052")
		if scenes[i]=="garden_art_gallery":
			await dropdown(node.asset_choice,"06-054")
			await dropdown(node.stage_choice,"06-055")
			node.show_asset("garden_gate")
			await take("06-065")
			node.gate_control.pressed.emit()
			await create_timer(.8).timeout
			await take("06-066")
		if scenes[i]=="roman_building_showcase":
			node.show_assembly()
			await take("06-056")
		if scenes[i]=="enchanted_garden_showcase":
			node.cycle.set_night_amount(0)
			await take("06-057")
			node.cycle.set_night_amount(1)
			node.show_garden()
			await take("06-058")
		if scenes[i] in ["rustic_garden_showcase","woodland_gathering_showcase"]:
			node.cycle.set_night_amount(1)
			await take("06-059" if scenes[i]=="rustic_garden_showcase" else "06-060")
		if scenes[i]=="climbing_vine_showcase":
			await dropdown(node.plant_choice,"06-061")
			await dropdown(node.support_choice,"06-062")
			var stage_control: OptionButton = node.find_children("*","OptionButton",true,false)[2]
			await dropdown(stage_control,"06-063")
			stage_control.select(0)
			stage_control.item_selected.emit(0)
			await take("06-064")
		node.free()
		await frames(3)
	if entries.has("AL-06-053"):
		var old = mount("res://scenes/plant_catalog.tscn")
		await take("06-053")
		old.free()
		await frames(3)

func run() -> void:
	assert(OS.get_environment("ALLOTMENT_VISUAL_ISOLATED")=="1")
	assert(DisplayServer.get_name()!="headless")
	out = OS.get_cmdline_user_args()[0]
	var job: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[1]))
	audit_source = job.source
	for entry in job.entries:
		entries[entry.id] = entry
		groups[entry.group] = true
	root.gui_embed_subwindows = true
	var layer := CanvasLayer.new()
	layer.layer = 100
	root.add_child(layer)
	badge = Label.new()
	badge.position = Vector2(520,1)
	badge.add_theme_font_size_override("font_size",12)
	badge.add_theme_color_override("font_shadow_color",Color.BLACK)
	badge.add_theme_constant_override("shadow_offset_x",1)
	badge.add_theme_constant_override("shadow_offset_y",1)
	layer.add_child(badge)
	if groups.has("01"): await starting()
	else: assert(not Profiles.new().create("Visual Playtest").is_empty())
	if groups.has("dressing_room"): await dressing_rooms()
	if groups.has("02"):
		assert(not Profiles.new().create("Visual Environment").is_empty())
		await environment()
	if groups.has("03"):
		assert(not Profiles.new().create("Visual Gardening").is_empty())
		await gardening()
	if groups.has("04"):
		assert(not Profiles.new().create("Visual Economy").is_empty())
		await economy()
	if groups.has("05"):
		assert(not Profiles.new().create("Visual Guides").is_empty())
		await guides()
	if groups.has("06"):
		assert(not Profiles.new().create("Visual Creator").is_empty())
		await creator()
	if groups.has("staging"): await staging()
	if groups.has("07"):
		assert(not Profiles.new().create("Visual Settings").is_empty())
		await system_screens()
	if groups.has("estate"): await estate()
	var report := {"captures":captures,"unavailable":unavailable,"checks":checks,"engine":Engine.get_version_info().string,"display":DisplayServer.get_name(),"adapter":RenderingServer.get_video_adapter_name(),"renderer":RenderingServer.get_current_rendering_method(),"fixture_weather_utc":"2026-06-15T12:00:00Z","fixture_profile":"Visual Playtest"}
	var file := FileAccess.open(out.path_join("runtime.json"),FileAccess.WRITE)
	file.store_string(JSON.stringify(report,"\t"))
	file.close()
	print("PASS actual visual inventory: ",captures.size()," screenshots")
	quit()

# The remaining categories use the same actual existing UI and isolated fixtures.
func planting_cursor(session, point: Vector2) -> void:
	var position: Vector3 = session.garden.to_global(Vector3(point.x,session.terrain.sample_height(point),point.y))
	Input.warp_mouse(world.camera.unproject_position(position))
	await frames(5)

func select_care(index: int) -> void:
	var session = world.market_garden
	session.reload_items()
	var latest := Store.new()
	var record: Dictionary = latest.data.placed[index]
	var model = null
	for node in session.roots[record.get("area","garden")].get_children():
		if node.get_meta("placement_record",{}).get("uid","")==record.uid: model = node
	assert(model!=null)
	pose(model.global_position+Vector3.UP*.3,3,.45,.4)
	world.plant_actions.specimen = model
	world.plant_actions.selected = record
	world.plant_actions.display()

func gardening() -> void:
	await new_world()
	await open_hud("shop")
	var screen = hud.market_screen
	screen._choose_basil_seeds()
	await take("03-001")
	screen._buy("basil@seed")
	hud._close()
	var session = world.market_garden
	assert(session.begin("basil@seed","garden"))
	await planting_cursor(session,Vector2(7,55))
	await take("03-002")
	await planting_cursor(session,Vector2.ZERO)
	await take("03-003")
	assert(session.place_at(Vector2(7,55)))
	session.finish()
	await select_care(0)
	world.plant_actions.hide()
	await take("03-004")
	world.plant_actions.display()
	await take("03-005")
	world.plant_actions.apply_care(false)
	await take("03-006")
	world.plant_actions.inspect()
	await take("03-007")
	var store := Store.new()
	var fixture: Dictionary = store.data.duplicate(true)
	fixture.placed[0].growth.started_at-=80*86400
	assert(store._commit(fixture))
	await select_care(0)
	await take("03-008")
	world.plant_actions.apply_care(true)
	await take("03-009")
	world.plant_actions.display()
	await take("03-010")
	world.plant_actions.confirm_return()
	await take("03-011")
	press(world.plant_actions,"Cancel")
	await take("03-012")
	world.plant_actions.transplant()
	await planting_cursor(session,Vector2(9,55))
	await take("03-014")
	assert(session.place_at(Vector2(9,55)))
	session.finish()
	await select_care(0)
	world.plant_actions.return_plant()
	await open_hud("inventory")
	hud.market_screen._show_placed()
	await take("03-013")
	hud._close()
	for pair in [["planter",Vector2(4,55)],["basil",Vector2(4,55)],["basil",session.glasshouse]]:
		assert(session.begin(pair[0],"garden"))
		assert(session.place_at(pair[1]))
		session.finish()
		pose(session.areas.garden.to_global(Vector3(pair[1].x,.7,pair[1].y)),5,.45,.5)
		if pair[0]=="basil":
			await take("03-015" if pair[1]==Vector2(4,55) else "03-016")
	pose(Vector3(0,.6,58),20,.8,.3)
	await take("03-017")
	assert(session.begin("lantern","courtyard"))
	await planting_cursor(session,Vector2(4,7))
	await take("03-018")
	session.angle = PI/2
	await take("03-019")
	assert(session.place_at(Vector2(4,7)))
	session.finish()
	pose(Vector3(4,.6,7),6,.3,.3)
	await take("03-020")
	assert(session.begin("lantern","courtyard"))
	await planting_cursor(session,Vector2(4,7))
	await take("03-021")
	session.finish()
	assert(session.begin("fountain","garden"))
	assert(session.place_at(Vector2(-8,55)))
	session.finish()
	pose(Vector3(-8,.8,55),8,.35,.5)
	await take("03-028")
	pose(Vector3(4,.6,7),5,.2,.3)
	world.garden_lighting.set_night_amount(.7)
	await take("03-029")
	world.garden_lighting.set_night_amount(0)
	# Existing stack model and support validator; no scene geometry is modified.
	assert(session.begin("roman_plinth","garden"))
	var point := Vector2(0,55)
	assert(session.place_at(point))
	var block: Dictionary = session.store.data.placed[-1]
	var elevation: float = Store.Stack.size(block.id).y
	session.finish()
	assert(session.begin("fluted_column_drum","garden"))
	assert(session.place_at(point,elevation,[block.uid]))
	session.finish()
	pose(session.areas.garden.to_global(Vector3(0,.7,55)),5,.3,.5)
	await take("03-030")
	world.open_ground_editor()
	var editor = world.ground_editor_session
	for i in editor.panel.TOOLS.size():
		editor.panel._select_tool(editor.panel.TOOLS[i])
		await take("03-%03d" % (40+i))
	await dropdown(editor.panel.category,"03-048")
	editor.panel.search.text = "no-such-material"
	editor.panel.search.text_changed.emit("no-such-material")
	assert(editor.panel.catalog_grid.get_child_count()==0)
	await take("03-049")
	editor.panel.search.text = ""
	editor.panel.search.text_changed.emit("")
	await scroll_to(editor.panel.color_picker)
	await take("03-050")
	await scroll_to(editor.panel.border_toggle)
	await take("03-051")
	await scroll_to(editor.panel.night_slider)
	await take("03-052")
	editor.panel.scroll.scroll_vertical = 0
	editor.panel._select_tool("line")
	editor._click(Vector2(-7,65))
	editor._click(Vector2(-7,70))
	await take("03-053")
	editor._action("undo")
	await take("03-054")
	editor._action("redo")
	await take("03-055")
	editor._action("save")
	await take("03-056")
	editor._action("load")
	await take("03-057")
	editor.close()
	checks.append("Seed purchase, placement, watering, mature fixture harvest, transplant and return used existing gameplay methods; editor undo/redo/save/load used isolated files.")
	await end_world()

func economy() -> void:
	await new_world()
	await open_hud("inventory")
	await take("04-015")
	var screen = hud.market_screen
	screen._show_placed()
	await take("04-017")
	screen._set_mode("market")
	var categories := ["All","Featured","Plants","Decor","Avatar","Tools","Seeds","Pinned"]
	for i in categories.size():
		screen.category = categories[i]
		screen.selected = "basil@seed" if i==6 else "straw_hat" if i==4 else "watering_can" if i==5 else "rose"
		screen.refresh()
		await take("04-%03d" % (1+i))
	screen._pin("rose")
	screen.category = "Pinned"
	screen.refresh()
	await take("04-009")
	screen.category = "All"
	screen.query = "basil"
	screen.find_child("Search",true,false).text = "basil"
	screen.find_child("Search",true,false).text_changed.emit("basil")
	screen.refresh()
	await take("04-010")
	screen.find_child("Search",true,false).text = "no-such-product"
	screen.find_child("Search",true,false).text_changed.emit("no-such-product")
	await take("04-011")
	screen.find_child("Search",true,false).text = ""
	screen.find_child("Search",true,false).text_changed.emit("")
	screen.owned_toggle.button_pressed = true
	await take("04-012")
	screen.owned_toggle.button_pressed = false
	screen.category = "Seeds"
	screen.selected = "basil@seed"
	screen.refresh()
	screen._buy("basil@seed")
	await take("04-013")
	var fixture: Dictionary = screen.store.data.duplicate(true)
	fixture.runes = 0
	assert(screen.store._commit(fixture))
	screen.refresh()
	await take("04-014")
	fixture.runes = 1250
	assert(screen.store._commit(fixture))
	for id in ["rose","lantern","straw_hat"]: screen._buy(id)
	screen._set_mode("backpack")
	screen.category = "All"
	screen.selected = "rose"
	screen.refresh()
	await take("04-016")
	var store := Store.new()
	assert(store.place("basil",Vector2(4,55),0))
	fixture = store.data.duplicate(true)
	fixture.placed[-1].growth.started_at-=60*86400
	assert(store._commit(fixture) and store.water(store.data.placed.size()-1) and store.harvest(store.data.placed.size()-1))
	screen.store = Store.new()
	screen.refresh()
	screen._show_placed()
	await take("04-018")
	var sell_control_found := false
	for control in screen.details.find_children("*","Button",true,false):
		if control.text.contains("Sell one for"):
			sell_control_found = true
			await scroll_to(control)
			break
	assert(sell_control_found,"Expected actual harvested-stock sale control")
	await take("04-034")
	screen._sell_harvest("basil")
	await take("04-019")
	screen._root_cutting()
	await take("04-020")
	screen._workshop()
	await take("04-021")
	screen._trade("pour")
	await take("04-022")
	screen._trade("apiary")
	await take("04-023")
	store = Store.new()
	fixture = store.data.duplicate(true)
	fixture.foraging = 60
	assert(store._commit(fixture))
	screen._workshop()
	await take("04-024","Apiary readiness seeded in disposable test data; no accelerated production feature is implied.")
	screen._trade("collect")
	await take("04-025")
	if entries.has("AL-02-017"):
		hud._close()
		pose(world.market_garden.hive.global_position+Vector3.UP*.35,2.4,.55,-PI/2)
		await take("02-017","Actual apiary and bee models; dry June fixture, not a general wildlife system.")
		await open_hud("inventory")
		screen = hud.market_screen
		screen._workshop()
	screen._trade("wick")
	screen._trade("pour")
	await take("04-026")
	screen._trade("stall")
	await take("04-027")
	screen._trade("sale","candle")
	await take("04-028")
	await scroll_to(screen.details.get_child(screen.details.get_child_count()-1))
	await take("04-035")
	screen._set_mode("backpack")
	screen._select("straw_hat")
	screen._equip_hat()
	await take("04-029")
	screen._select("lantern")
	screen._preview("lantern")
	await take("04-030")
	await dropdown(screen.stage_choice,"04-031")
	for i in [1,2]:
		screen._set_mode("market")
		screen.category = "Plants"
		screen.shop_stage = [0,2,3,4][i]
		screen.stage_choice.select(i)
		screen.selected = Store.Catalog.stage_id("basil",screen.shop_stage)
		screen.refresh()
		await take("04-%03d" % (31+i))
	hud._close()
	for i in 9:
		var garden = world.get_node("Garden_%02d" % (i+1))
		pose(garden.to_global(Vector3(8,1,47)),13,.3,garden.rotation.y+.3)
		await take("04-%03d" % (50+i))
	checks.append("Actual seed buying, produce sale, cutting, hive collection, candle craft and local stall sale exercised with fictional fixture state.")
	await end_world()

func creator() -> void:
	await new_world()
	await open_hud("inventory")
	var screen = hud.market_screen
	screen._edit("")
	var editor = screen.editor
	var audit_official = load("res://features/item_catalog/authoring_store.gd")
	assert(audit_official.call("availability").is_empty())
	await take("06-001")
	await dropdown(editor.get_child(2),"06-002")
	var materials: Array = editor.form.find_children("*","OptionButton",true,false)
	await dropdown(materials[0],"06-003")
	var color: ColorPickerButton = editor.form.find_children("*","ColorPickerButton",true,false)[0]
	await scroll_to(color)
	color.get_popup().popup_centered()
	await take("06-004")
	color.get_popup().hide()
	editor.draft.ingredients = {"wax":1,"wick":1}
	editor.refresh_inputs()
	await scroll_to(editor.inputs)
	await take("06-005")
	var name_field: LineEdit = editor.form.get_child(0).get_child(1)
	name_field.text = ""
	name_field.text_changed.emit("")
	editor.save(true)
	assert(not screen.status.text.begins_with("Saved to official catalog") and not screen.status.text.is_empty())
	await take("06-006")
	name_field.text = "Visual audit candle"
	name_field.text_changed.emit(name_field.text)
	editor.save(true)
	var saved: String = screen.selected
	assert(saved.begins_with("design_") and screen.status.text.begins_with("Saved to official catalog"),screen.status.text)
	var verified_store = Store.new()
	assert(verified_store.official_snapshot.has(saved))
	await take("06-007")
	screen._edit(saved)
	await take("06-008")
	screen.editor.draft.flavor = "Disposable audit catalog entry"
	screen.editor.save(false)
	assert(screen.selected==saved and screen.status.text.begins_with("Saved to official catalog"),screen.status.text)
	verified_store = Store.new()
	assert(verified_store.official_snapshot[saved].flavor=="Disposable audit catalog entry")
	await take("06-009")
	screen._edit(saved)
	screen.editor.draft.name = "Visual audit candle duplicate"
	screen.editor.save(true)
	assert(screen.selected!=saved and screen.selected.begins_with("design_") and screen.status.text.begins_with("Saved to official catalog"),screen.status.text)
	await take("06-010")
	screen._edit("candle")
	await take("06-011")
	screen._edit("basil")
	await take("06-012")
	screen._edit("straw_hat")
	await take("06-013")
	screen._edit("fountain")
	await take("06-014")
	if entries.has("AL-06-020"):
		await scroll_to(screen.editor.inputs)
		await take("06-020")
	if entries.has("AL-06-018") or entries.has("AL-06-019"):
		screen._edit(saved)
		var ingredient: OptionButton = screen.editor.form.find_children("*","OptionButton",true,false)[1]
		await dropdown(ingredient,"06-018")
		for n in ingredient.item_count:
			if ingredient.get_item_metadata(n)==saved: ingredient.select(n); break
		await scroll_to(ingredient)
		press(screen.editor.form,"Set")
		assert(screen.status.text=="An item cannot be its own ingredient.")
		await take("06-019")
	if entries.has("AL-06-016"):
		var git_path := ProjectSettings.globalize_path("res://").trim_suffix("/").get_base_dir().path_join(".git")
		assert(DirAccess.rename_absolute(git_path,git_path+"-hidden")==OK)
		screen._edit("candle")
		screen.editor.save(false)
		assert(screen.status.text.contains("checkout"))
		await take("06-016")
		assert(DirAccess.rename_absolute(git_path+"-hidden",git_path)==OK)
	if entries.has("AL-06-017"):
		screen._edit(saved)
		var concurrent = Store.new()
		var recipe: Dictionary = concurrent.official_snapshot[saved].duplicate(true)
		recipe.flavor = "Concurrent fixture revision"
		assert(concurrent.save_design(recipe,saved,audit_official.call("revision",concurrent.official_snapshot[saved]))==saved)
		screen.editor.save(false)
		assert(screen.status.text.contains("changed after"))
		await take("06-017")
	checks.append("Official catalog create/edit/duplicate/save executed using the unchanged official writer inside the disposable project COPY only; original catalog fingerprint unchanged.")
	await end_world()

func system_screens() -> void:
	await new_world()
	await open_hud("settings")
	await take("07-001")
	hud.find_child("SmoothEdges",true,false).button_pressed = true
	await take("07-016")
	hud.find_child("SmoothEdges",true,false).button_pressed = false
	press(hud,"Save garden now")
	await take("07-002")
	var store := Store.new()
	var saved := FileAccess.get_file_as_bytes(store.path)
	var damaged := FileAccess.open(store.path,FileAccess.WRITE)
	damaged.store_string("{broken audit fixture")
	damaged.close()
	press(hud,"Save garden now")
	await take("07-003")
	world.local_vault._notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	await take("07-004")
	var dialog = world.local_vault.get_node("QuitAfterSaveFailure")
	dialog.canceled.emit()
	await frames(2)
	var restored := FileAccess.open(store.path,FileAccess.WRITE)
	restored.store_buffer(saved)
	restored.close()
	await open_hud("weather")
	# The real panel wraps its controls in a scrolling body after construction.
	var panel = hud.active_content if prop(hud,"active_content")!=null else null
	if panel==null:
		for child in hud.find_children("*","Control",true,false):
			if prop(child,"fahrenheit")!=null: panel = child; break
	assert(panel!=null)
	await take("07-005")
	panel.unit_button.pressed.emit()
	await take("07-006")
	var preview = hud.find_child("WeatherPreview",true,false)
	if preview!=null:
		await scroll_to(preview)
		await take("07-007")
		await dropdown(preview,"07-008")
	press(hud,"Find city")
	await take("07-009")
	var destinations := ["world_map","friends","messages","events","challenges"]
	for i in destinations.size():
		await open_hud(destinations[i])
		await take("07-%03d" % (10+i))
	await open_hud("settings")
	for control in hud.find_children("*","CheckButton",true,false):
		if control.text=="Weather visuals": control.button_pressed = false
	await take("07-015")
	checks.append("Corrupt-market fixture produced save failure and quit-confirmation UI; cancellation and original isolated bytes restored. No real save touched and no network request made.")
	await end_world()

func estate() -> void:
	await new_world("res://estate.tscn")
	await take("02-030")
	assert(world.estate.select_starting("Garden_02"))
	world.selected_estate_garden = 2
	world.estate_panel.open()
	await take("02-031")
	assert(not world.estate.acquire("Garden_03"))
	world.estate_panel.message = world.estate.last_error
	world.estate_panel.open()
	await take("02-032")
	assert(world.estate.grant_test_runes(100) and world.estate.acquire("Garden_03"))
	world.estate_panel.open()
	await take("02-033")
	world.estate_panel.close()
	var boundary: Vector3 = world.get_node("Garden_02").to_global(Vector3(sin(PI/9)*100,.6,cos(PI/9)*100))
	pose(boundary,44,.8,1.1)
	await take("02-034")
	assert(world.set_estate_boundary(2,true))
	await take("02-035")
	var atrium_wanted := false
	for n in range(36,43): atrium_wanted = atrium_wanted or entries.has("AL-02-%03d" % n)
	if not atrium_wanted:
		await end_world()
		return
	var store := Store.new()
	var fixture: Dictionary = store.data.duplicate(true)
	fixture.runes = 40000
	assert(store._commit(fixture))
	await open_hud("shop")
	var screen = hud.market_screen
	var id := "greenhouse_atrium_multilevel_01"
	var price_catalog = load("res://features/market/catalog.gd")
	var cost: int = price_catalog.call("rune_cost",price_catalog.call("by_id",id))
	screen._select(id)
	await take("02-036")
	screen.details.get_node("Buy").pressed.emit()
	assert(screen.store.data.runes==40000-cost and screen.store.count(id)==1)
	await take("02-037","Charged %d Runes; canonical catalog 40000, this branch defaults to explicit TEST PRICES." % cost)
	hud._close()
	var garden = world.market_garden
	assert(garden.begin(id,"garden_02"))
	await planting_cursor(garden,Vector2(-35,120))
	await take("02-038")
	assert(garden.place_at(Vector2(-35,120)))
	var atrium: Node3D = garden.placed_root.get_child(0)
	garden.finish()
	pose(atrium.global_position+Vector3.UP*2,24,.3,.4+atrium.global_rotation.y)
	await take("02-039")
	pose(atrium.to_global(Vector3(0,1.7,-2.5)),2,.03,atrium.global_rotation.y+PI)
	await take("02-040")
	var player: CharacterBody3D = world.player
	player.use_requested_direction = true
	player.global_position = atrium.to_global(Vector3(-2.5,.08,.2))
	await walk_atrium(atrium,Vector3.BACK,160)
	assert(atrium.to_local(player.global_position).y>1.56)
	pose(player.global_position+Vector3.UP*.8,4,.15,atrium.global_rotation.y+.9)
	await take("02-041")
	await walk_atrium(atrium,Vector3.RIGHT,145)
	assert(atrium.to_local(player.global_position).y>3.16)
	pose(player.global_position+Vector3.UP*.8,4,.15,atrium.global_rotation.y+1.7)
	await take("02-042")
	checks.append("Separate estate branch: free selection/acquisition, hedge opening, atrium purchase/placement at the displayed price and actual collision-based stair/mezzanine traversal passed.")
	await end_world()

func walk_atrium(atrium: Node3D, direction: Vector3, ticks: int) -> void:
	world.set_walking_mode(true)
	world.player.velocity = Vector3.ZERO
	for tick in ticks:
		var heading := (atrium.global_basis*direction).rotated(Vector3.UP,-world.orbit)
		world.player.requested_direction = Vector2(heading.x,heading.z)
		await physics_frame
	world.player.requested_direction = Vector2.ZERO


func dressing_rooms() -> void:
	var title = mount("res://features/title/title_screen.tscn")
	title._open_profiles(false)
	await take("01-064")
	title.free()
	await frames(3)
	await new_world()
	current_scene = world
	await take("01-065")
	press(world.get_node("ExplorationControls"),"Your garden self · Dressing room")
	await scene_changed
	world = null
	hud = null
	var avatar = current_scene
	assert(prop(avatar,"interface")!=null,"This revision predates the hybrid room; use its legacy avatar IDs instead.")
	await frames(10)
	avatar.select_stage("french_cottage",false)
	avatar.apply_preset(0)
	await take("01-054")
	avatar.interface.show_category(4)
	avatar.interface.stage_choice.select(1)
	avatar.interface.stage_choice.item_selected.emit(1)
	await take("01-055")
	avatar.rotate_by(.8)
	await take("01-056","Rotation controller command applied to the live rig; 2D artwork remains fixed.")
	avatar.reset_camera()
	avatar.zoom_by(-100)
	await frames(60)
	await take("01-057","Camera moved to its closest clamped distance; avatar mesh scale unchanged.")
	avatar.reset_camera()
	avatar.interface.show_category(0)
	avatar.interface.edit_color("skin_color","Skin tone")
	await take("01-058")
	avatar.interface.hex_field.text = "865a42"
	avatar.interface.hex_field.text_submitted.emit("865a42")
	# The authored Woodland preset supplies a coordinated dark skin/lip palette.
	avatar.apply_preset(2)
	avatar.controls.apron_enabled.button_pressed = false
	avatar.interface.show_category(1)
	avatar.controls.hair_style.select(2)
	avatar.controls.hair_style.item_selected.emit(2)
	await take("01-059")
	avatar.interface.show_category(2)
	avatar.controls.outfit_style.select(1)
	avatar.controls.outfit_style.item_selected.emit(1)
	await take("01-060")
	avatar.interface.show_category(3)
	avatar.controls.apron_enabled.button_pressed = true
	await take("01-061")
	avatar.interface.show_category(0)
	avatar.controls.height.value = 1.1
	avatar.controls.face_width.value = .35
	await frames(3)
	await scroll_to(avatar.controls.eye_spacing)
	await take("01-062")
	press(avatar,"Save look")
	assert(avatar.Appearance.load_saved()==avatar.look)
	await take("01-063")
	var started := Time.get_ticks_usec()
	await frames(60)
	checks.append("Hybrid room: 60 steady preview frames in %.2f seconds on the recorded software adapter at 1920x1080; not a production-GPU benchmark." % ((Time.get_ticks_usec()-started)/1000000.0))
	if entries.has("AL-01-066"):
		root.size = Vector2i(1920,1440)
		root.content_scale_size = Vector2i(960,720)
		await frames(12)
		assert(avatar.interface.category_choice.visible and not avatar.interface.navigation.visible)
		await take("01-066","Actual 1920x1440 window; isolated logical UI size 960x720 to exercise the compact layout, with uniform 2x scaling. No PNG resizing.")
		root.size = Vector2i(1920,1080)
		root.content_scale_size = Vector2i(1280,720)
		await frames(8)
	var need_fit := false
	for suffix in ["068","069","070","071","072"]: need_fit = need_fit or entries.has("AL-01-"+suffix)
	if need_fit:
		assert(prop(avatar.character,"apron_source")!=null,"Fitted inspection views require the avatar polish revision.")
		var saved_preview: Dictionary = avatar.look.duplicate(true)
		avatar.look.hat_enabled = false
		avatar.look.hair_style = "bun"
		avatar._sync()
		avatar.interface.show_category(3)
		avatar.zoom_by(-100)
		await frames(50)
		await take("01-068","Hat removed using the existing appearance option; closer camera inspects the actual fitted neck and hair lining.")
		avatar.rotate_by(PI*.5)
		await take("01-069","Live profile view of neck, hair, pendant and shoulder strap fit.")
		avatar.reset_camera()
		avatar.rotate_by(PI)
		await take("01-070","Bun/hat-off inspection exposes the continuous rear shoulder strap.")
		avatar.reset_camera()
		avatar.rotate_by(.65)
		avatar.character.set_motion(true)
		avatar.character.animator.advance(.35)
		avatar.character.animator.pause()
		await take("01-071","Existing Walk animation paused on an actual rigged pose for trouser/apron inspection; no new animation or cloth physics is claimed.")
		avatar.character.set_motion(false)
		if entries.has("AL-01-072"):
			assert(ResourceLoader.exists("res://assets/characters/gardener/soft_forms.gd"),"Body inspection requires the soft-form revision.")
			avatar.look.satchel_enabled = false
			avatar._sync()
			avatar.set_process(false)
			avatar.character.rotation.y = .18
			avatar.character.animator.advance(.15)
			avatar.character.animator.pause()
			avatar.camera.position = Vector3(.025,1.02,1.60)
			avatar.camera.look_at(Vector3(0,1.0,0))
			await take("01-072","Actual shared rig, closer torso/hand camera inspection fixture; no image resizing, new finger animation or gameplay camera mode.")
			avatar.set_process(true)
			avatar.character.set_motion(true)
			avatar.character.set_motion(false)
		avatar.look = saved_preview
		avatar._sync()
		avatar.reset_camera()
	var expected: Dictionary = avatar.look.duplicate(true)
	press(avatar,"Save & enter")
	await scene_changed
	world = current_scene
	for index in 12: await physics_frame
	assert(world.player.get_node("Visual").appearance == expected)
	world.garden_lighting.set_night_amount(0)
	world.set_walking_mode(false)
	pose(world.player.global_position+Vector3.UP,3.8,.12,.2)
	await take("01-067","Actual Save & enter route; the existing garden player loaded the exact saved appearance dictionary. Garden camera/lighting are inspection fixtures.")
	checks.append("Hybrid room: actual garden vault-backed entry, room switch, existing hair/outfit/toggle/height/color controls, atomic appearance Save and real garden re-entry retained one appearance identity.")
	await end_world()
