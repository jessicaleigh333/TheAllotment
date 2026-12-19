extends Control
## Static fitting samples. Kept independent of the playable avatar and its save data.
const SAMPLES := [
	[preload("res://assets/characters/fittings/hazel-vest.png"), preload("res://assets/characters/fittings/hazel-apron.png")],
	[preload("res://assets/characters/fittings/rowan-vest.png"), preload("res://assets/characters/fittings/rowan-apron.png")]
]
var figure := TextureRect.new()
var panel := PanelContainer.new()
var shadow := TextureRect.new()
var gardener := 0
var garment := 0
var opener: Button
var previous: Array[Control] = []
var options: Array[Button] = []

func setup(ui) -> void:
	name = "FittingRoom"
	hide()
	ui.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var tint := ColorRect.new()
	tint.color = Color(0.08,0.10,0.05,0.24)
	add_child(tint)
	tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := GradientTexture2D.new()
	shade.fill = GradientTexture2D.FILL_RADIAL
	shade.fill_from = Vector2(.5,.5)
	shade.fill_to = Vector2(1,.5)
	shade.gradient = Gradient.new()
	shade.gradient.colors = PackedColorArray([Color(.09,.04,.01,.71),Color(.09,.04,.01,0)])
	shadow.texture = shade
	shadow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	add_child(shadow)
	figure.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	figure.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	add_child(figure)
	add_child(panel)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation",12)
	scroll.add_child(body)
	ui._label(body,"The fitting room",25)
	for section in 2:
		ui._label(body,["Gardener","Work clothes"][section],17)
		var group := ButtonGroup.new()
		for choice in 2:
			var title: String = [["Hazel · Female","Rowan · Male"],["Walking waistcoat","Camomile apron"]][section][choice]
			var button: Button = ui._button(body,title,choose.bind(section,choice))
			button.toggle_mode = true
			button.button_group = group
			button.add_theme_color_override("font_pressed_color",Color("ffd47b"))
			options.append(button)
	ui._label(body,"Preview only. Your saved gardener stays as you left them.",15)
	ui._button(body,"Back to clothing",close)
	resized.connect(arrange)

func arrange() -> void:
	var width := minf(330,size.x * .43)
	panel.size = Vector2(width,minf(size.y-36,480))
	panel.position = Vector2(size.x-width-24,(size.y-panel.size.y)*.5)
	figure.size = Vector2(maxf(1,panel.position.x),size.y)
	var scale_h := minf(size.y,figure.size.x*1.8)
	shadow.size = Vector2(scale_h*.32,scale_h*.048)
	shadow.position = Vector2(figure.size.x*.5,size.y*.5+scale_h*.463)-shadow.size*.5

func open(button: Button) -> void:
	if visible: return
	opener = button
	var ui = get_parent()
	for part in [ui.preview_root,ui.header,ui.context,ui.footer,ui.actions,ui.navigation]:
		if part.visible:
			previous.append(part)
			part.hide()
	show()
	arrange()
	choose(0,gardener)
	options[gardener].grab_focus()

func choose(section: int, value: int) -> void:
	if section == 0: gardener = value
	else: garment = value
	figure.texture = SAMPLES[gardener][garment]
	options[gardener].button_pressed = true
	options[2+garment].button_pressed = true

func close() -> void:
	if not visible: return
	hide()
	for part in previous: part.show()
	previous.clear()
	get_parent()._layout()
	opener.grab_focus()

func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
