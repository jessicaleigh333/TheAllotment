extends Node3D
## Local wildlife is transient. No player data, calendar or inventory writes.
const Air := preload("res://features/wildlife/air.gd")
const Duck := preload("res://features/wildlife/mallard.gd")
const SKY := preload("res://features/wildlife/watch_sky.gdshader")
const FLYWAY := Vector3(0,46,-98)
const Species := preload("res://features/wildlife/species.gd")
const DISPLAY_SECONDS: int = Species.STARLING.minutes*60
var world
var clock
var flight := Air.new()
var pool := Node3D.new()
var swim_phase := 0.
var water_signature := []
var water_radius := 0.
var watch := Camera3D.new()
var controls := CanvasLayer.new()
var label := Label.new()
var switch_view := Button.new()
var sky_mat := ShaderMaterial.new()
var watching := false
var waterside := false
var phase := ""
var last_tick := -1
var time := 0.
var target := FLYWAY
var zoom := 36.
var saved_hud := true
var saved_move := true
var pond_elapsed := 0.
var night := false
var owl := Node3D.new()

# British pilot. Garden UTC dusk is 18:00-20:00. Start varies by date.
# The window and rendering budget are design settings, not historic census data.
static func window(day: int) -> int:
	return 18*3600+60*(14+posmod(day*17,26))

static func schedule(stamp: int) -> String:
	var month := int(Time.get_datetime_dict_from_unix_time(stamp).month)
	var t := posmod(stamp,86400)
	var start := window(floori(stamp/86400.))
	if month in Species.STARLING.roost_months and t >= start and t < start+DISPLAY_SECONDS: return "roost"
	if t >= 6*3600+1800 and t < 19*3600+1200: return "day"
	return "night"

func configure(garden) -> void:
	world = garden
	clock = world.get_node("GardenWeather")
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(flight)
	flight.position = FLYWAY
	add_child(pool)
	for male in [true,false]:
		var bird := Duck.new()
		pool.add_child(bird)
		bird.build(male)
	pool.hide()
	build_owl()
	add_child(watch)
	watch.current = false
	watch.environment = Environment.new()
	watch.environment.background_mode = Environment.BG_SKY
	watch.environment.sky = Sky.new()
	sky_mat.shader = SKY
	watch.environment.sky.sky_material = sky_mat
	watch.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	watch.environment.ambient_light_color = Color("e2e5ec")
	watch.environment.ambient_light_energy = .56
	add_child(controls)
	controls.layer = 20
	controls.hide()
	var bar := PanelContainer.new()
	bar.theme = preload("res://features/garden_theme.gd").build()
	controls.add_child(bar)
	bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bar.offset_top = -58
	var style := StyleBoxFlat.new()
	style.bg_color = Color(.043,.075,.062,.88)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 9
	style.content_margin_bottom = 9
	bar.add_theme_stylebox_override("panel",style)
	var row := HBoxContainer.new()
	bar.add_child(row)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_color_override("font_color",Color("fff0ce"))
	label.add_theme_font_size_override("font_size",16)
	label.clip_text = true
	row.add_child(label)
	row.add_child(switch_view)
	switch_view.pressed.connect(func() -> void: set_view(not waterside))
	for value in ["−","+","Back to garden"]:
		var button := Button.new()
		button.text = value
		button.custom_minimum_size.x = 42
		button.pressed.connect(command.bind(value))
		row.add_child(button)
	update_clock()
	update_water()

func build_owl() -> void:
	# A single pale nocturnal hunter with broad, slow wings on a low hunting beat.
	add_child(owl)
	var form := Duck.new()
	owl.add_child(form)
	form.part(owl,Vector3.ZERO,Vector3(.09,.081,.21),"c89660")
	form.part(owl,Vector3(0,0,-.178),Vector3(.085,.092,.078),"eee2c3")
	form.part(owl,Vector3(0,-.029,.008),Vector3(.082,.063,.212),"f4e7cd")
	form.part(owl,Vector3(0,0,.19),Vector3(.092,.018,.12),"9a795b")
	for a in [-1,1]:
		var wing := Node3D.new()
		owl.add_child(wing)
		form.part(wing,Vector3(a*.207,0,0),Vector3(.214,.023,.103),"c69b70")
		form.part(wing,Vector3(a*.381,.002,.03),Vector3(.161,.017,.098),"aa845e")
		for k in 5:
			form.part(wing,Vector3(a*(.49-.01*k),0,-.044+.036*k),Vector3(.083,.01,.022),"d4b48a")
		form.part(owl,Vector3(.034*a,0,-.25),Vector3.ONE*.012,"241717")

func update_clock() -> void:
	var stamp: int = clock.timestamp()
	last_tick = stamp
	var next := schedule(stamp)
	if phase != next:
		phase = next
		night = phase == "night"
		owl.visible = night
		flight.visible = not night
		if not night: flight.configure(phase=="roost",427+floori(stamp/86400.))
		if watching: set_view(waterside)
	var hour := posmod(stamp,86400)/3600.
	sky_mat.set_shader_parameter("night",1. if night else 0.)
	sky_mat.set_shader_parameter("dusk",maxf(smoothstep(17.,18.7,hour),1.-smoothstep(6.,8.,hour)))

func update_water() -> void:
	var ponds = null
	if world.ground_editor_session != null and world.ground_editor_session.sculpt != null:
		ponds = world.ground_editor_session.sculpt.ponds
	var signature := []
	if ponds != null:
		for mesh in ponds.get_children(): signature.append(mesh.get_instance_id())
	if signature == water_signature: return
	water_signature = signature
	water_radius = 0.
	if ponds != null:
		for record in ponds.records:
			var center := Vector2(record.seed[0],record.seed[1])
			for radius in Species.MALLARD.swim_radii:
				if radius <= water_radius: break
				var safe := true
				for k in 32:
					var dir := Vector2.from_angle(TAU*k/32.)
					for margin in [-.32,0.,.32]:
						if ponds.at(center+dir*(radius+margin)) != record.id:
							safe = false
							break
					if not safe: break
				if safe:
					water_radius = radius
					pool.position = Vector3(center.x,record.level+.006,center.y)
					break
	pool.visible = water_radius > 0.
	if watching: set_view(waterside and pool.visible)

func command(value: String) -> void:
	if value == "Back to garden":
		end_watch()
		return
	zoom = clampf(zoom+(-4. if value == "+" else 4.),16.,68.)

func begin_watch() -> void:
	if watching or world.ui_panel_open: return
	saved_hud = world.get_node("GameHUD").visible
	saved_move = world.player.movement_enabled
	world.player.cancel_walk()
	world.player.movement_enabled = false
	world.dragging = false
	world.plant_actions.hide()
	world.get_node("GameHUD").hide()
	world.get_node("ExplorationControls").hide()
	watching = true
	controls.show()
	watch.make_current()
	set_view(false)

func set_view(water: bool) -> void:
	waterside = water and pool.visible
	switch_view.visible = pool.visible
	switch_view.text = "Watch the sky" if waterside else "Watch the pond"
	var text := "Starling murmuration   ·   Winter roost"
	if night: text = "Barn owl   ·   Night patrol"
	elif not flight.mass and int(Time.get_datetime_dict_from_unix_time(clock.timestamp()).month) not in Species.STARLING.roost_months:
		text = "Starlings   ·   Watch for winter displays from November to February"
	elif not flight.mass:
		var start := window(floori(clock.timestamp()/86400.))
		text = "Starlings   ·   Nov–Feb dusk displays   ·   Dusk cue %02d:%02d UTC" % [floori(start/3600.),floori(start/60.)%60]
	if waterside: text = "Mallards   ·   Open pond water"
	elif not pool.visible: text += "     /     Create a broad pond to attract mallards"
	label.text = text
	if not clock.use_system_clock: label.text = "Preview   /   "+text
	zoom = 35. if waterside or flight.mass else 24.
	target = focus_point()
	frame_view(1.)

func end_watch() -> void:
	watching = false
	controls.hide()
	world.camera.make_current()
	world.get_node("GameHUD").visible = saved_hud
	world.get_node("ExplorationControls").show()
	world.player.movement_enabled = saved_move

func focus_point() -> Vector3:
	if waterside: return pool.get_child(0).global_position+Vector3.UP*.14
	if night: return owl.position
	var center := Vector3.ZERO
	for p in flight.motion.points: center += p
	return FLYWAY+center/flight.motion.points.size()

func frame_view(blend: float) -> void:
	target = target.lerp(focus_point(),blend)
	watch.fov = lerpf(watch.fov,zoom,blend)
	if waterside:
		watch.position = target+Vector3(.38,.66,1.84)
	elif night:
		watch.position = target+Vector3(0,-2.,13.)
	elif flight.mass: watch.position = Vector3(0,10,17)
	else: watch.position = target+Vector3(0,-10,53)
	watch.look_at(target)

func _input(event: InputEvent) -> void:
	if not watching: return
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		end_watch()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		command("+" if event.button_index == MOUSE_BUTTON_WHEEL_UP else "−")
		get_viewport().set_input_as_handled()

func _unhandled_input(_event: InputEvent) -> void:
	if watching: get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	time += delta
	if clock.timestamp() != last_tick: update_clock()
	pond_elapsed += delta
	if pond_elapsed >= 1.:
		pond_elapsed = 0.
		update_water()
	if flight.visible: flight.advance(delta)
	if night:
		var path := Vector3(24*sin(time*.26),float(Species.OWL.hunting_height)+sin(time*.55)*2,-51+10*sin(time*.52))
		owl.position = path
		owl.rotation.y = atan2(-6.24*cos(time*.26),-5.2*cos(time*.52))
		owl.rotation.z = sin(time*.26)*.36
		var flap := .55*sin(time*19.)*smoothstep(-.5,.4,sin(time*.91))
		owl.get_child(1).rotation.z = -flap
		owl.get_child(2).rotation.z = flap
	if pool.visible:
		swim_phase += delta*(.05 if night else .32)/water_radius
		for i in 2:
			var bird = pool.get_child(i)
			var a := swim_phase+i*1.35
			bird.position = Vector3(sin(a),0,cos(a))*water_radius
			bird.rotation.y = a
			bird.swim(time+i*3.,night)
	if watching:
		sky_mat.set_shader_parameter("seconds",time)
		frame_view(1.-exp(-delta*5.))
