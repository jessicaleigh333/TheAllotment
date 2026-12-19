extends PanelContainer
signal action(id: String)
var radius: SpinBox
var strength: SpinBox
var water_level: SpinBox
var depth: SpinBox
var apply_water: Button
var level: SpinBox
var tool := "raise"
var status: Label
var controls: VBoxContainer

func _ready() -> void:
	position=Vector2(16,16)
	custom_minimum_size=Vector2(300,0)
	theme=preload("res://features/garden_theme.gd").build()
	var box := StyleBoxFlat.new()
	box.bg_color=Color(.10,.16,.10,.93)
	box.border_color=Color("bfa36a")
	box.set_border_width_all(1)
	box.set_corner_radius_all(12)
	box.content_margin_left=16; box.content_margin_right=16
	box.content_margin_top=12; box.content_margin_bottom=12
	add_theme_stylebox_override("panel",box)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation",10)
	add_child(body)
	var heading := Button.new()
	heading.text="Terrain & Water  ▾"
	heading.tooltip_text="Collapse"
	body.add_child(heading)
	controls=VBoxContainer.new()
	body.add_child(controls)
	heading.pressed.connect(func() -> void:
		controls.visible=not controls.visible
		heading.text="Terrain & Water  ▾" if controls.visible else "Terrain & Water  ▸"
		reset_size())
	var tools := HBoxContainer.new()
	controls.add_child(tools)
	var group := ButtonGroup.new()
	for id in ["raise","lower","smooth","level","dig","fill","drain"]:
		if id=="dig":
			tools=HBoxContainer.new()
			controls.add_child(tools)
		var button := Button.new()
		button.text="Dig pond" if id=="dig" else id.capitalize()
		button.tooltip_text=id.capitalize()
		button.toggle_mode=true
		button.button_group=group
		button.button_pressed=id==tool
		button.pressed.connect(func() -> void:
			action.emit("cancel")
			tool=id)
		tools.add_child(button)
	radius=_number(controls,"Radius (m)",1,12,.5,4)
	strength=_number(controls,"Strength (m/s)",.05,2,.05,.6)
	level=_number(controls,"Level elevation (m)",-1.5,8,.05,.1)
	water_level=_number(controls,"Water level (m)",-1.4,7.9,.05,0)
	depth=_number(controls,"Dig depth (m)",.1,1.5,.1,1)
	water_level.value_changed.connect(func(_value: float) -> void: action.emit("cancel"))
	apply_water=Button.new()
	apply_water.text="Apply water preview"
	apply_water.disabled=true
	apply_water.pressed.connect(func() -> void: action.emit("apply_water"))
	controls.add_child(apply_water)
	var history := HBoxContainer.new()
	controls.add_child(history)
	for item in [["Undo","undo"],["Redo","redo"],["Save","save"],["Cancel","cancel"]]:
		var button := Button.new()
		button.text=item[0]
		button.pressed.connect(func() -> void: action.emit(item[1]))
		history.add_child(button)
	var note := Label.new()
	note.text="Fill / Drain: click a basin, preview, Apply\nSafe elevation: −1.5 to 8 m • gentle grades"
	note.add_theme_font_size_override("font_size",12)
	controls.add_child(note)
	status=Label.new()
	status.custom_minimum_size.x=280
	status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	controls.add_child(status)
	for item in [["Surfaces & paths","surfaces"],["Return to garden","close"]]:
		var button := Button.new()
		button.text=item[0]
		button.pressed.connect(func() -> void: action.emit(item[1]))
		body.add_child(button)

func _number(parent: Node, label: String, low: float, high: float, step: float, value: float) -> SpinBox:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var title := Label.new()
	title.text=label
	title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	row.add_child(title)
	var number := SpinBox.new()
	number.min_value=low; number.max_value=high; number.step=step; number.value=value
	row.add_child(number)
	return number

func set_status(message: String) -> void:
	status.text=message

func pointer_on_ui(p: Vector2) -> bool:
	return get_global_rect().has_point(p)
