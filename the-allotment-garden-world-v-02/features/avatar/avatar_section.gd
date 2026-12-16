extends Node3D
## Illustrated stages and an isolated live 3D preview; the garden uses the same rig/save.
const Appearance := preload("res://features/avatar/appearance.gd")
const Rooms := preload("res://features/avatar/dressing_rooms.gd")
const Interface := preload("res://features/avatar/dressing_room_ui.gd")
const FULL_DISTANCE := 3.95
const CLOSE_DISTANCE := 1.95
var look := Appearance.defaults()
var character
var interface
var status: Label
var controls: Dictionary = {}
var syncing := false
var preview_walk := false
var turntable := false
var stage_id := ""
var preview: SubViewport
var camera: Camera3D
var key_light: DirectionalLight3D
var fill_light: DirectionalLight3D
var target_distance := FULL_DISTANCE
var distance := FULL_DISTANCE
var dragging := false
var touches: Dictionary = {}
var pinch_distance := 0.0

func _ready() -> void:
	look = Appearance.load_saved()
	stage_id = Rooms.load_selected()
	interface = Interface.new()
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(interface)
	interface.build(self)
	preview = interface.preview
	_build_stage()
	select_stage(stage_id, false)
	_sync()

func _build_stage() -> void:
	var stage := Node3D.new()
	stage.name = "PortraitStage"
	stage.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	preview.add_child(stage)
	character = preload("res://assets/characters/gardener/gardener_visual.tscn").instantiate()
	character.name = "AvatarPreview"
	stage.add_child(character)
	character.apply_appearance(look)
	var environment := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	var panorama := PanoramaSkyMaterial.new()
	panorama.panorama = preload("res://assets/third_party/poly_haven/spruit_sunrise/spruit_sunrise_1k.hdr")
	panorama.energy_multiplier = .6
	var sky := Sky.new()
	sky.sky_material = panorama
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	env.sky = sky
	env.sky_rotation = Vector3(0,deg_to_rad(115),0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_energy = .32
	env.ambient_light_color = Color("f2eee6")
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.environment = env
	stage.add_child(environment)
	key_light = DirectionalLight3D.new()
	key_light.rotation_degrees = Vector3(-25,-28,0)
	stage.add_child(key_light)
	fill_light = DirectionalLight3D.new()
	fill_light.rotation_degrees = Vector3(12,28,0)
	fill_light.light_color = Color("e6edf7")
	stage.add_child(fill_light)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-26,145,0)
	rim.light_energy = .28
	rim.light_color = Color("fff0dc")
	stage.add_child(rim)
	# Transparent contact patch grounds the rig without a 3D room or plinth.
	var shadow := MeshInstance3D.new()
	shadow.name = "ContactShadow"
	var plane := PlaneMesh.new()
	plane.size = Vector2(.85,.6)
	shadow.mesh = plane
	shadow.position.y = .002
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color(0,0,0,.38),Color(0,0,0,0)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(.5,.5)
	texture.fill_to = Vector2(1,.5)
	texture.width = 128
	texture.height = 128
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_texture = texture
	shadow.material_override = material
	stage.add_child(shadow)
	camera = Camera3D.new()
	camera.name = "PortraitCamera"
	camera.fov = 36
	camera.current = true
	stage.add_child(camera)
	_update_camera()

func select_stage(id: String, remember: bool = true) -> void:
	var scene := Rooms.find_scene(id)
	stage_id = scene.id
	interface.set_stage(scene)
	if key_light != null:
		key_light.light_color = scene.key_color
		key_light.light_energy = scene.key_energy
		fill_light.light_energy = scene.fill_energy
	if remember and not Rooms.save_selected(stage_id):
		status.text = "Room changed for this visit. Could not remember it on this device."

func change_value(key: String, value: Variant) -> void:
	if syncing: return
	look[key] = value
	interface.preset_choice.select(0)
	character.apply_appearance(look)
	status.text = "Preview changed. Save this look to wear it in the garden."

func _sync() -> void:
	syncing = true
	interface.sync_appearance(look)
	syncing = false
	character.apply_appearance(look)

func apply_preset(index: int) -> void:
	look = Appearance.defaults()
	if index == 1:
		look.merge({"hair_style":"bob","hair_color":"442e29ff","brow_color":"442e29ff","skin_color":"ba8667ff","lip_color":"9e6b65ff","outfit_color":"a19ab8ff","ribbon_color":"cbb8c8ff","flower_color":"d8c4eaff"},true)
	elif index == 2:
		look.merge({"hair_style":"braids","skin_color":"865a42ff","lip_color":"895c54ff","outfit_style":"trousers","hair_color":"352c26ff","brow_color":"352c26ff","outfit_color":"8b765cff","ribbon_color":"9d9b7cff","eye_color":"735b3fff","apron_enabled":true},true)
	_sync()
	interface.preset_choice.select(index+1)
	status.text = "Preset previewed. Save this look to keep it."

func save_look() -> bool:
	var saved := Appearance.save(look)
	status.text = "Saved. You will wear this look in the garden." if saved else "Could not save this appearance. Your previous saved look has been kept."
	return saved

func enter_garden() -> void:
	if save_look(): get_tree().change_scene_to_file("res://main.tscn")

func reset_camera() -> void:
	target_distance = FULL_DISTANCE
	distance = FULL_DISTANCE
	character.rotation.y = 0
	turntable = false
	dragging = false
	touches.clear()
	pinch_distance = 0
	_update_camera()

func zoom_by(amount: float) -> void:
	target_distance = clampf(target_distance+amount,CLOSE_DISTANCE,FULL_DISTANCE)

func rotate_by(amount: float) -> void:
	turntable = false
	character.rotation.y = wrapf(character.rotation.y+amount,-PI,PI)

func preview_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			dragging = event.pressed
			if dragging: interface.preview_input_area.grab_focus()
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			zoom_by(-.22 if event.button_index == MOUSE_BUTTON_WHEEL_UP else .22)
	elif event is InputEventMouseMotion and dragging:
		rotate_by(event.relative.x*.009)
	elif event is InputEventScreenTouch:
		if event.pressed: touches[event.index] = event.position
		else: touches.erase(event.index)
		pinch_distance = _touch_distance()
	elif event is InputEventScreenDrag and touches.has(event.index):
		touches[event.index] = event.position
		if touches.size() == 1: rotate_by(event.relative.x*.009)
		elif touches.size() == 2:
			var next_distance := _touch_distance()
			if pinch_distance > 0: zoom_by((pinch_distance-next_distance)*.008)
			pinch_distance = next_distance
	elif event is InputEventMagnifyGesture:
		zoom_by((1.0-event.factor)*1.5)
	elif event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_LEFT: rotate_by(-.18)
			KEY_RIGHT: rotate_by(.18)
			KEY_UP, KEY_EQUAL, KEY_KP_ADD: zoom_by(-.22)
			KEY_DOWN, KEY_MINUS, KEY_KP_SUBTRACT: zoom_by(.22)
			KEY_R: reset_camera()
			# Leave Tab and standard UI navigation to Godot's focus system.
			_: return
	else:
		return
	interface.preview_input_area.accept_event()

func _touch_distance() -> float:
	if touches.size() != 2: return 0
	var points := touches.values()
	return (points[0] as Vector2).distance_to(points[1])

func _input(event: InputEvent) -> void:
	# End drags outside the preview; panel interactions never orbit the avatar.
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed: dragging = false
	if event is InputEventScreenTouch and not event.pressed:
		touches.erase(event.index)
		pinch_distance = _touch_distance()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		dragging = false
		touches.clear()
		pinch_distance = 0

func _update_camera() -> void:
	if camera == null: return
	var close := inverse_lerp(FULL_DISTANCE,CLOSE_DISTANCE,distance)
	var focus_height := lerpf(.91,1.24,close)*float(look.height)
	var camera_distance := distance*float(look.height)
	camera.position = Vector3(0,focus_height+.08,camera_distance)
	camera.look_at(Vector3(0,focus_height,0))
	camera.h_offset = 0
	camera.v_offset = 0
	if preview.size.y > 0:
		var anchor: Vector2 = Rooms.find_scene(stage_id).ground_anchor
		var target: Vector2 = anchor*interface.get_viewport_rect().size-interface.preview_root.position
		# At full-body distance, place the actual projected feet on the art's floor anchor.
		# Face zoom gradually releases Y anchoring to keep the face centered.
		var projected := camera.unproject_position(Vector3.ZERO)
		# Measure the projection basis so the anchor also survives aspect/keep-mode changes.
		camera.h_offset = 1
		var horizontal := camera.unproject_position(Vector3.ZERO).x-projected.x
		camera.h_offset = 0
		camera.v_offset = 1
		var vertical := camera.unproject_position(Vector3.ZERO).y-projected.y
		camera.v_offset = 0
		if absf(horizontal) > .001: camera.h_offset = (target.x-projected.x)/horizontal
		if absf(vertical) > .001: camera.v_offset = (target.y-projected.y)/vertical*(1-close)

func _process(delta: float) -> void:
	if character == null: return
	if turntable: character.rotation.y += delta*.4
	distance = lerpf(distance,target_distance,1-exp(-12*delta))
	_update_camera()
