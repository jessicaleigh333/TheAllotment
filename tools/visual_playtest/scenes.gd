extends SceneTree
## Capture driver only. Loaded externally against the selected game's res:// tree.
## All saves are isolated by the Python launcher; never invoke against real saves.
const Profiles := preload("res://features/profiles/local_profiles.gd")
const Store := preload("res://features/market/market_store.gd")
var out := ""
var world
var hud
var captures: Array[Dictionary] = []
var unavailable: Array[Dictionary] = []
var checks: Array[String] = []
var badge: Label

func _initialize() -> void: call_deferred("run")

func frames(count: int = 5) -> void:
	for frame in count: await process_frame
	await RenderingServer.frame_post_draw

func prop(object: Object, key: String):
	for entry in object.get_property_list():
		if entry.name==key: return object.get(key)
	return null

func snap(id: String, title: String, access: String, kind: String = "playable", notes: String = "") -> void:
	badge.text = id+" · isolated visual test · "+kind
	await frames()
	var picture := root.get_texture().get_image()
	assert(not picture.is_empty() and picture.get_width()>=1280)
	assert(picture.save_png(out.path_join(id+".png"))==OK)
	captures.append({"id":id,"title":title,"file":id+".png","access":access,"kind":kind,"notes":notes,"width":picture.get_width(),"height":picture.get_height(),"captured_at":Time.get_datetime_string_from_system(true)+"Z"})
	print("CAPTURE ",id)

func missing(id: String, reason: String) -> void:
	unavailable.append({"id":id,"reason":reason})
	print("UNAVAILABLE ",id,": ",reason)

func pose(focus: Vector3, distance: float, pitch: float, orbit: float = 0.0) -> void:
	world.set_walking_mode(false)
	world.focus = focus
	world.distance = distance
	world.pitch = pitch
	world.orbit = orbit
	world._update_camera()

func asset(node: Node, id: String):
	if node is Node3D and node.get_meta("garden_asset","")==id: return node
	for child in node.get_children():
		var found = asset(child,id)
		if found!=null: return found
	return null

func mount(path: String):
	var scene = load(path).instantiate()
	root.add_child(scene)
	return scene

func open_hud(id: String) -> void:
	hud._close()
	await frames(2)
	var button = hud.find_child(id.to_pascal_case(),true,false)
	assert(button is Button,"Missing actual HUD destination: "+id)
	button.pressed.emit()
	await frames()

func run() -> void:
	assert(OS.get_environment("ALLOTMENT_VISUAL_ISOLATED")=="1","Use the isolated Python launcher")
	assert(DisplayServer.get_name()!="headless","A real graphical renderer is required")
	out = OS.get_cmdline_user_args()[0]
	assert(DirAccess.make_dir_recursive_absolute(out)==OK)
	var layer := CanvasLayer.new()
	layer.layer = 100
	root.add_child(layer)
	badge = Label.new()
	badge.position = Vector2(330,1)
	badge.add_theme_font_size_override("font_size",12)
	badge.add_theme_color_override("font_shadow_color",Color.BLACK)
	badge.add_theme_constant_override("shadow_offset_x",1)
	badge.add_theme_constant_override("shadow_offset_y",1)
	layer.add_child(badge)
	assert(not Profiles.new().create("Visual Playtest").is_empty())
	var title = mount("res://features/title/title_screen.tscn")
	await snap("title-screen","Title and seasonal menu","F5 → title screen")
	title.find_child("Login",true,false).pressed.emit()
	await snap("profile-menu","Local profile selection","Title → Login","playable","Fictional local profile; no account or network login.")
	title.free()
	await frames(2)
	world = mount("res://main.tscn")
	await frames(10)
	hud = world.get_node("GameHUD")
	# Actual click-to-walk command; no native mouse-control claim is made.
	world.set_walking_mode(true)
	var start: Vector3 = world.player.global_position
	var goal := start+Vector3.RIGHT*1.5
	world.player.walk_to_screen(world.camera,world.camera.unproject_position(goal),true)
	for frame in 60: await physics_frame
	assert(world.player.global_position.distance_to(start)>.2,"Avatar did not move")
	checks.append("Actual avatar click-to-walk command moved the player more than 0.2 m.")
	world.get_node("GardenWeather").set_simulation_time(int(Time.get_unix_time_from_datetime_string("2026-06-15T12:00:00")))
	world.garden_lighting.set_night_amount(0)
	var effects = prop(world,"weather_effects")
	if effects!=null: effects.set_preview("Clear")
	pose(Vector3(0,.5,13),12,.18,.1)
	await snap("garden-courtyard","Courtyard and walking avatar","Enter garden","playable","Default neighborhood; day lighting preview; fixed fixture weather clock.")
	pose(Vector3.ZERO,420,1.3,.15)
	await snap("gardens-overview","Nine-garden overview","Garden → camera pan/zoom","inspection","Inspection camera; existing layout and acreage unchanged.")
	pose(Vector3(0,.5,58),42,.82,.18)
	await snap("garden-01","Garden 01 and raised beds","Garden 01","inspection","Existing scenery before fixture planting; camera repositioned for coverage.")
	var greenhouse = asset(world.get_node("Garden_01"),"greenhouse")
	if greenhouse!=null:
		pose(greenhouse.global_position+Vector3.UP*1.3,10,.3,.6)
		await snap("greenhouse-exterior","Existing garden greenhouse","Garden 01 → outer utility area","playable","Existing small greenhouse, separate from the luxury atrium study.")
		pose(greenhouse.to_global(Vector3(0,1.35,.5)),1.2,.01,PI)
		await snap("greenhouse-interior","Greenhouse interior inspection","Existing greenhouse","inspection","Camera inspection of actual geometry; this alone does not verify walking or climate simulation.")
	else: missing("greenhouse","No greenhouse asset found in Garden 01 on the selected revision.")
	pose(world.player.global_position+Vector3.UP*.9,3,.04,.1)
	await snap("avatar-garden","Avatar in the game world","Garden → walking mode","inspection","Camera close-up; existing avatar and fitted hat.")
	# Seeded fixture records use existing store operations, never the official writer.
	var store := Store.new()
	assert(store.buy("basil") and store.place("basil",Vector2(4,55),0))
	var fixture := store.data.duplicate(true)
	fixture.placed[-1].growth.started_at -= 60*86400
	assert(store._commit(fixture) and store.water(store.data.placed.size()-1))
	assert(store.harvest(store.data.placed.size()-1))
	checks.append("Fixture mature basil harvested through the actual store; no official catalog write.")
	for id in ["rose","lantern","wax","wick"]: assert(store.buy(id))
	world.market_garden.reload_items()
	pose(Vector3(0,.5,13),12,.18,.1)
	await open_hud("shop")
	var screen = hud.market_screen
	screen.category = "Plants"
	screen.selected = "basil"
	screen.refresh()
	await snap("shop-plants","Shop and plant model preview","Shop → Plants")
	screen.category = "Seeds"
	screen.shop_stage = 0
	screen.stage_choice.select(0)
	screen.selected = "basil@seed"
	screen.refresh()
	await snap("shop-seeds","Seed shop","Shop → Seeds","playable","Prices are those implemented by the selected commit.")
	screen._set_mode("catalog")
	screen.category = "Plants"
	screen.shop_stage = 4
	screen.stage_choice.select(3)
	screen.selected = "lavender"
	screen.refresh()
	await snap("botanical-catalog","Playable botanical catalog","Shop/Backpack → Botanical catalog","playable","Runtime species catalog; research intake entries are not all playable 3D profiles.")
	await open_hud("inventory")
	hud.market_screen.planted_items_button.pressed.emit()
	await snap("backpack-harvest","Backpack and harvest stock","Backpack → Plants and harvest","fixture","Fictional 60-day-old mature basil, watering record and harvested sprigs.")
	await open_hud("inventory")
	hud.market_screen.create_button.pressed.emit()
	await snap("item-creator","Developer Item Creator","Backpack → + Create New Item","playable","Editor opened only; no official catalog save is performed.")
	await open_hud("inventory")
	hud.market_screen.workshop.pressed.emit()
	await snap("workshop","Apiary, workshop and local shop controls","Backpack → Workshop & shop","playable","Shows implemented controls; a screenshot is not full production-chain acceptance.")
	await open_hud("weather")
	await snap("weather-panel","Weather and forecast","Weather icon","fixture","Fixed June fixture clock; not a fetched live-weather response.")
	hud._close()
	await frames(2)
	if effects!=null:
		effects.set_preview("Rain & wind")
		await create_timer(.7).timeout
		await snap("rain-wind","Rain and wind effects","Weather → development preview","fixture","Explicit rain/wind visual override; not historical observations.")
		effects.set_preview("Clear")
	else: missing("rain-wind","Rain/wind PR #83 is not in this game revision.")
	world.garden_lighting.set_night_amount(1)
	await snap("night-garden","Night lighting","Garden lighting → night preview","fixture","Manual night preview; no clock, plant age or normal save changes.")
	world.garden_lighting.set_night_amount(0)
	for entry in [["help","help-guide","Louise and Growing Guide"],["journal","garden-diary","Garden Diary"],["settings","settings","Settings and local vault"],["world_map","world-map","World Map placeholder"]]:
		await open_hud(entry[0])
		await snap(entry[1],entry[2],"Garden → "+entry[2],"placeholder" if entry[0]=="world_map" else "playable")
	for destination in ["friends","messages","events","challenges"]:
		var panel = load("res://features/%s/screen.tscn" % destination).instantiate()
		missing(destination,"Placeholder panel: "+panel.text.replace("\n"," ") if panel is Label else "Not exercised by this capture run; no connected behavior is verified.")
		panel.free()
	hud._close()
	world.open_ground_editor()
	await snap("garden-editor","Surface and paths editor","Shovel/trowel → Garden Editor","playable","Local demo Garden 01; no paint stroke or terrain edit is applied.")
	world.ground_editor_session.close()
	world.free()
	await frames(3)
	var avatar = mount("res://features/avatar/screen.tscn")
	var hybrid: bool = prop(avatar,"interface") != null
	await snap("avatar-workshop","Hybrid dressing room" if hybrid else "Standalone avatar appearance workshop","Profile or garden → Your garden self · Dressing room" if hybrid else "F6 on features/avatar/screen.tscn","beta" if hybrid else "standalone","Two illustrated stages with an existing live avatar; no appearance save is performed by this smoke capture." if hybrid else "Not exposed by current main-game navigation; no appearance save is performed.")
	avatar.free()
	await frames(3)
	var study = mount("res://staging/greenhouse_atrium_study.tscn")
	await snap("atrium-study","Multilevel greenhouse study","F6 on staging/greenhouse_atrium_study.tscn","staging","Dimension/collision rehearsal; playable purchase/estate integration exists separately in unmerged #45/#66, not this scene.")
	study.free()
	var report := {"captures":captures,"unavailable":unavailable,"checks":checks,"engine":Engine.get_version_info().string,"display":DisplayServer.get_name(),"adapter":RenderingServer.get_video_adapter_name(),"renderer":RenderingServer.get_current_rendering_method(),"fixture_weather_utc":"2026-06-15T12:00:00Z","fixture_profile":"Visual Playtest"}
	var file := FileAccess.open(out.path_join("runtime.json"),FileAccess.WRITE)
	file.store_string(JSON.stringify(report,"\t"))
	file.close()
	print("PASS actual visual playtest: ",captures.size()," screenshots; ",unavailable.size()," access limitations recorded")
	quit()
