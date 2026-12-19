extends SceneTree
## Use isolated XDG roots and ALLOTMENT_AVATAR_TEST_ISOLATED=1; never real player data.
const Profiles := preload("res://features/profiles/local_profiles.gd")
const Appearance := preload("res://features/avatar/appearance.gd")
const Rooms := preload("res://features/avatar/dressing_rooms.gd")
var room
func _initialize() -> void: call_deferred("verify")
func frames(count: int = 4) -> void:
	for index in count: await process_frame
func mouse(position: Vector2, button: int, pressed: bool = true) -> void:
	var event := InputEventMouseButton.new()
	event.position = position
	event.button_index = button
	event.pressed = pressed
	root.push_input(event,true)
func key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	root.push_input(event,true)
func open_from_profile(title: Node) -> void:
	for button in title.profile_panel.find_children("*","Button",true,false):
		if button.text == "Your garden self · Dressing room":
			button.pressed.emit()
			return
	assert(false,"Missing profile dressing-room entry")
func verify() -> void:
	assert(OS.get_environment("ALLOTMENT_AVATAR_TEST_ISOLATED") == "1","Run with isolated test saves")
	var profiles := Profiles.new()
	assert(profiles.read().profiles.is_empty(),"Use an empty isolated save directory")
	var profile_a := profiles.create("Dressing room A")
	assert(not profile_a.is_empty())
	var look := Appearance.defaults()
	look.hair_style = "bob"
	look.skin_color = "865a42ff"
	assert(Appearance.save(look))
	var title = load("res://features/title/title_screen.tscn").instantiate()
	root.add_child(title)
	current_scene = title
	title._open_profiles(false)
	open_from_profile(title)
	await scene_changed
	room = current_scene
	await frames(12)
	assert(room.look == look)
	assert(room.preview.own_world_3d and room.preview.transparent_bg)
	assert(room.preview.world_3d != root.world_3d)
	assert(room.character.appearance == look)
	var original_scale: Vector3 = room.character.scale
	var ui = room.interface
	var center: Vector2 = ui.preview_root.position+ui.preview_root.size*.5
	mouse(center,MOUSE_BUTTON_LEFT)
	var drag := InputEventMouseMotion.new()
	drag.position = center+Vector2(80,0)
	drag.relative = Vector2(80,0)
	drag.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(drag,true)
	mouse(center+Vector2(80,0),MOUSE_BUTTON_LEFT,false)
	assert(absf(room.character.rotation.y) > .5,"Preview GUI drag did not rotate the real avatar")
	mouse(center,MOUSE_BUTTON_WHEEL_UP)
	assert(room.target_distance < room.FULL_DISTANCE)
	var zoom: float = room.target_distance
	var rotation: float = room.character.rotation.y
	ui.show_category(0)
	var panel_point: Vector2 = ui.context.position+Vector2(100,120)
	mouse(panel_point,MOUSE_BUTTON_WHEEL_UP)
	assert(room.target_distance == zoom,"Panel scrolling zoomed the preview")
	assert(room.character.rotation.y == rotation)
	ui.edit_color("skin_color","Skin tone")
	await frames()
	ui.hex_field.grab_focus()
	key(KEY_RIGHT)
	assert(room.character.rotation.y == rotation,"Typing in a field rotated the avatar")
	ui.preview_input_area.grab_focus()
	key(KEY_RIGHT)
	assert(room.character.rotation.y != rotation,"Focused preview keyboard controls failed")
	key(KEY_TAB)
	assert(root.gui_get_focus_owner() != ui.preview_input_area,"Tab must leave the avatar preview")
	ui.hex_field.text = "335577"
	ui.hex_field.text_submitted.emit(ui.hex_field.text)
	assert(room.look.skin_color == "335577ff")
	ui.rgb[0].value = 80
	assert(Color.html(room.look.skin_color).r8 == 80)
	var edited: Dictionary = room.look.duplicate(true)
	room.select_stage("waterfall_terrace")
	assert(room.look == edited)
	assert(Rooms.load_selected() == "waterfall_terrace")
	assert(not Rooms.save_selected("not-a-room"))
	room.zoom_by(-100)
	assert(room.target_distance == room.CLOSE_DISTANCE)
	room.zoom_by(100)
	assert(room.target_distance == room.FULL_DISTANCE)
	room.reset_camera()
	assert(room.look == edited and room.stage_id == "waterfall_terrace")
	assert(room.character.scale == original_scale,"Camera zoom rescaled the rig")
	for height in [.9,1.1]:
		room.change_value("height",height)
		room._update_camera()
		var foot: Vector2 = room.camera.unproject_position(Vector3.ZERO)+ui.preview_root.position
		var anchor: Vector2 = Rooms.find_scene(room.stage_id).ground_anchor*root.get_visible_rect().size
		assert(foot.distance_to(anchor)<5,"Feet drifted away from the stage anchor")
		assert(room.camera.unproject_position(Vector3(0,1.85*height,0)).y>0,"Full-body camera clipped the head")
	room.change_value("height",1.0)
	# A compact landscape layout keeps controls beside the live avatar.
	var baseline_size := root.content_scale_size
	root.content_scale_size = Vector2i(960,720)
	await frames(8)
	assert(not ui.navigation.visible and ui.category_choice.visible)
	assert(ui.context.get_rect().end.x <= root.get_visible_rect().size.x)
	assert(ui.footer.get_rect().end.x <= ui.context.position.x)
	assert(ui.actions.get_rect().end.y <= root.get_visible_rect().size.y)
	assert(ui.header.size.y < 110,"Header grew over the portrait")
	root.content_scale_size = baseline_size
	await frames(8)
	# Gesture logic uses local positions, with independent touch indexes.
	var touch := InputEventScreenTouch.new()
	touch.pressed = true
	touch.index = 0
	touch.position = Vector2(50,100)
	room.preview_input(touch)
	touch = touch.duplicate()
	touch.index = 1
	touch.position = Vector2(150,100)
	room.preview_input(touch)
	var gesture := InputEventScreenDrag.new()
	gesture.index = 1
	gesture.position = Vector2(200,100)
	room.preview_input(gesture)
	assert(room.target_distance < room.FULL_DISTANCE,"Pinch did not zoom")
	room.reset_camera()
	assert(room.save_look())
	edited = room.look.duplicate(true)
	assert(Appearance.load_saved() == edited)
	room.free()
	await frames()
	room = load("res://features/avatar/screen.tscn").instantiate()
	root.add_child(room)
	current_scene = room
	await frames(8)
	assert(room.look == edited and room.stage_id == "waterfall_terrace")
	var profile_b := profiles.create("Dressing room B")
	assert(not profile_b.is_empty())
	assert(Appearance.load_saved() == Appearance.defaults())
	assert(Rooms.load_selected() == "french_cottage")
	assert(profiles.activate(profile_a))
	# Real save-and-enter route, existing player visual and existing vault exit route.
	room.enter_garden()
	await scene_changed
	for index in 12: await physics_frame
	var world = current_scene
	assert(world.player.get_node("Visual").appearance == edited,"Garden did not use the saved identity")
	world.player.position = Vector3(2,.2,18)
	var mirror: Button = world.get_node("GameHUD").find_child("DressingRoom",true,false)
	assert(mirror.visible and mirror.icon != null and mirror.tooltip_text.contains("Dressing room"))
	if OS.get_environment("MIRROR_CAPTURE") != "":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_environment("MIRROR_CAPTURE"))
	mouse(mirror.get_global_rect().get_center(),MOUSE_BUTTON_LEFT)
	mouse(mirror.get_global_rect().get_center(),MOUSE_BUTTON_LEFT,false)
	await scene_changed
	await frames(8)
	room = current_scene
	assert(room.look == edited and room.stage_id == "waterfall_terrace")
	var session = JSON.parse_string(FileAccess.get_file_as_string(Profiles.save_root()+"session.json"))
	assert(is_equal_approx(session.position[0],2),"Garden exit did not save the existing session")
	assert(FileAccess.file_exists(Profiles.save_root()+"vault/latest.zip"))
	var backup := ZIPReader.new()
	assert(backup.open(Profiles.save_root()+"vault/latest.zip") == OK)
	assert(backup.get_files().has("avatar/dressing_room.cfg"))
	backup.close()
	room.free()
	await frames()
	# The Create Account route uses the same editor without entering an existing profile.
	title = load("res://features/title/title_screen.tscn").instantiate()
	root.add_child(title)
	current_scene = title
	title._open_profiles(true)
	title.profile_panel.find_child("ProfileName",true,false).text = "Dressing room C"
	open_from_profile(title)
	await scene_changed
	room = current_scene
	await frames(8)
	assert(room.look == Appearance.defaults() and room.stage_id == "french_cottage")
	assert(profiles.read().profiles.size() == 3)
	room.free()
	await frames()
	print("PASS hybrid dressing room: actual GUI drag/wheel/focus isolation, RGB/hex, zoom bounds, touch logic, grounded heights, profile isolation, save/reopen and real garden/vault round trip")
	quit()
