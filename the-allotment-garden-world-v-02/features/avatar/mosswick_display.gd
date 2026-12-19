extends Control
## A separate viewport keeps the player's appearance, preview pose and camera intact.
var view := SubViewport.new()
var display := SubViewportContainer.new()
var figure: Node3D
var camera := Camera3D.new()
var caption := PanelContainer.new()
var dragging := false
var touch := -1

func build(ui: Control) -> void:
	name = "MosswickDisplay"
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_DRAG
	focus_mode = Control.FOCUS_ALL
	tooltip_text = "Drag to turn Mosswick. Double-click to face forward."
	add_child(display)
	display.mouse_filter = Control.MOUSE_FILTER_IGNORE
	display.stretch = true
	display.add_child(view)
	view.own_world_3d = true
	view.transparent_bg = true
	view.gui_disable_input = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	var stage := Node3D.new()
	view.add_child(stage)
	var source: Node = ui.preview.get_node("PortraitStage")
	for node in source.get_children():
		if node is WorldEnvironment or node is DirectionalLight3D:
			var lighting := node.duplicate()
			if lighting is DirectionalLight3D:
				lighting.light_energy *= .86
			stage.add_child(lighting)
		if node.name == "ContactShadow":
			var shade := node.duplicate() as MeshInstance3D
			shade.scale = Vector3(1.35,1,1.65)
			shade.material_override = node.material_override.duplicate()
			shade.material_override.albedo_color = Color(1,1,1,.95)
			stage.add_child(shade)
			for side in [-1,1]:
				var foot := node.duplicate() as MeshInstance3D
				foot.scale = Vector3(.46,1,.78)
				foot.position = Vector3(side*.105,.004,.066)
				stage.add_child(foot)
				stage.add_child(foot.duplicate())
	figure = preload("res://assets/characters/mosswick/Mosswick.glb").instantiate()
	stage.add_child(figure)
	for part in figure.find_children("*","MeshInstance3D",true,false):
		for surface in part.mesh.get_surface_count():
			var source_material: Material = part.mesh.surface_get_material(surface)
			if source_material is StandardMaterial3D:
				var finish := source_material.duplicate() as StandardMaterial3D
				if finish.emission_enabled: finish.emission_energy_multiplier = .34
				finish.roughness = maxf(.33,finish.roughness)
				part.set_surface_override_material(surface,finish)
	stage.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.position = Vector3(-.72,1.42,5)
	camera.look_at(Vector3(0,.755,0))
	camera.current = true
	add_child(caption)
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color("1c291eea")
	style.border_color = Color("d6b879")
	style.set_border_width_all(1)
	style.set_corner_radius_all(18)
	style.set_content_margin_all(6)
	style.content_margin_left = 20
	style.content_margin_right = 20
	caption.add_theme_stylebox_override("panel",style)
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.text = "Mosswick   ·   Drag to rotate"
	label.add_theme_font_override("font",ui.atelier.reading_font)
	label.add_theme_font_size_override("font_size",17)
	label.add_theme_color_override("font_color",Color("ffe5ae"))
	caption.add_child(label)
	resized.connect(_fit)
	_fit()

func _fit() -> void:
	var show_name := size.x > 266 and size.y > 310
	caption.visible = show_name
	display.size = Vector2(size.x,maxf(2,size.y-(46 if show_name else 0)))
	camera.size = maxf(1.71,1.24*display.size.y/maxf(1,size.x))
	camera.h_offset = -clampf((size.x/display.size.y-0.79)*.61,0,.15)
	camera.v_offset = .035
	caption.reset_size()
	caption.position = Vector2((size.x-caption.size.x)/2-camera.h_offset*display.size.y/camera.size,size.y-caption.size.y-8)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		dragging = event.pressed
		if event.double_click: figure.rotation.y = 0
	elif event is InputEventMouseMotion and dragging and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		figure.rotate_y(event.relative.x*.012)
	elif event is InputEventScreenTouch:
		touch = event.index if event.pressed else -1
	elif event is InputEventScreenDrag and touch == event.index:
		figure.rotate_y(event.relative.x*.012)
	elif event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_LEFT: figure.rotate_y(-.2)
			KEY_RIGHT: figure.rotate_y(.2)
			KEY_HOME: figure.rotation.y = 0
			_: return
	else: return
	accept_event()
