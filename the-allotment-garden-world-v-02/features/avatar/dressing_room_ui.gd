extends Control
## Real controls around a transparent portrait viewport. No UI is baked into art.
const Rooms := preload("res://features/avatar/dressing_rooms.gd")
const CATEGORIES := ["Appearance","Hair","Clothing","Accessories","Dressing room"]
const GOLD := Color("d4ba7e")
const INK := Color("fff2d5")
const SKIN := ["f5d9c6","eac2a7","d9a380","ba8667","a46f50","865a42","65432f","432d26"]
const COLORS := ["eee5cf","b8a27e","714a33","352c26","667b56","385d82","a19ab8","b78683"]
var atelier := preload("res://features/avatar/atelier.gd").new()
var fitting := preload("res://features/avatar/fitting_room.gd").new()
var fit_button: Button
var human: Button
var unique: Button
var workshop
var preview: SubViewport
var preview_input_area: Control
var preview_root: Control
var background: TextureRect
var header: PanelContainer
var navigation: PanelContainer
var context: PanelContainer
var footer: PanelContainer
var actions: PanelContainer
var pages: Array[Control] = []
var category_choice: OptionButton
var category_buttons: Array[Button] = []
var stage_choice: OptionButton
var preset_choice: OptionButton
var stage_title: Label
var color_key := "skin_color"
var color_title: Label
var color_box: VBoxContainer
var hex_field: LineEdit
var rgb: Array[HSlider] = []
var swatches: Array[Button] = []
var palette_sync := false

func build(owner_node: Node) -> void:
	workshop = owner_node
	name = "DressingRoomUI"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = _theme()
	background = TextureRect.new()
	background.name = "IllustratedRoom"
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	preview_root = Control.new()
	preview_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(preview_root)
	var display := SubViewportContainer.new()
	display.name = "LiveAvatarViewport"
	display.stretch = true
	display.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview_root.add_child(display)
	display.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	preview = SubViewport.new()
	preview.name = "Portrait"
	preview.own_world_3d = true
	preview.transparent_bg = true
	preview.gui_disable_input = true
	preview.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	preview.msaa_3d = Viewport.MSAA_2X
	display.add_child(preview)
	preview_input_area = Control.new()
	preview_input_area.name = "RotateZoomAvatar"
	preview_input_area.focus_mode = Control.FOCUS_ALL
	preview_input_area.mouse_default_cursor_shape = Control.CURSOR_DRAG
	preview_input_area.tooltip_text = "Drag to rotate • Wheel / pinch to zoom\nFocus here: arrows rotate / zoom, R resets the camera"
	preview_root.add_child(preview_input_area)
	preview_input_area.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	preview_input_area.gui_input.connect(workshop.preview_input)
	preview_input_area.mouse_exited.connect(func() -> void: workshop.dragging = false)
	header = _panel("Heading")
	var heading := HBoxContainer.new()
	header.add_child(heading)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(titles)
	_label(titles,"Your garden self",28).autowrap_mode = TextServer.AUTOWRAP_OFF
	stage_title = _label(titles,"",14)
	stage_title.autowrap_mode = TextServer.AUTOWRAP_OFF
	category_choice = OptionButton.new()
	category_choice.name = "CompactCategories"
	for title in CATEGORIES: category_choice.add_item(title)
	category_choice.item_selected.connect(show_category)
	heading.add_child(category_choice)
	var back := _button(heading,"Back to title",func() -> void: get_tree().change_scene_to_file("res://features/title/title_screen.tscn"))
	back.size_flags_horizontal = Control.SIZE_SHRINK_END
	navigation = _panel("Categories")
	var nav := VBoxContainer.new()
	navigation.add_child(nav)
	_label(nav,"YOUR WARDROBE",14)
	for index in CATEGORIES.size():
		var button := _button(nav,CATEGORIES[index],show_category.bind(index))
		button.toggle_mode = true
		category_buttons.append(button)
	_label(nav,"Drag the avatar to rotate. Wheel or pinch to zoom. Reset view keeps your look.",14)
	context = _panel("ContextEditor")
	var scroll := ScrollContainer.new()
	scroll.name = "ContextScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	context.add_child(scroll)
	var body := VBoxContainer.new()
	body.custom_minimum_size.x = 240
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation",12)
	scroll.add_child(body)
	for title in CATEGORIES:
		var page := VBoxContainer.new()
		page.name = title.replace(" ","")
		page.add_theme_constant_override("separation",9)
		body.add_child(page)
		pages.append(page)
		_label(page,title,23)
	_label(pages[0],"All gardeners can choose either option.",14)
	human = _button(pages[0],"Design a human character",func() -> void:
		show_category(0)
		preset_choice.grab_focus()
		workshop.status.text = "Choose a preset or customise your gardener below.")
	unique = _button(pages[0],"Request a unique character",func() -> void: atelier.open(unique))
	_label(pages[0],"Garden-inspired presets",14)
	var presets := OptionButton.new()
	preset_choice = presets
	presets.name = "GardenPresets"
	presets.add_item("Saved / custom look")
	for title in ["Rose garden","Lavender morning","Woodland wanderer"]: presets.add_item(title)
	presets.item_selected.connect(func(index: int) -> void:
		if index > 0: workshop.apply_preset(index-1))
	pages[0].add_child(presets)
	_button(pages[0],"Restore original look",func() -> void:
		workshop.look = workshop.Appearance.defaults()
		workshop._sync()
		preset_choice.select(1)
		workshop.status.text = "Original look previewed. Save it to keep it.")
	_build_appearance(pages[0])
	_choice(pages[1],"Hair style","hair_style",["long","bob","braids","bun"],["Long soft waves","Wavy bob","Garden braids","Romantic bun"])
	_color_buttons(pages[1],[["Hair","hair_color"]])
	fit_button = _button(pages[2],"Preview new gardeners",func() -> void: fitting.open(fit_button))
	_choice(pages[2],"Outfit","outfit_style",["dress","trousers"],["Floral garden dress","Waistcoat & trousers"])
	_color_buttons(pages[2],[["Dress / waistcoat","outfit_color"],["Blouse / apron","blouse_color"]])
	_label(pages[2],"The current garden wardrobe. More garment shapes and cultural collections are in development.",14)
	for item in [["Hat","hat_enabled"],["Flowers on hat","flowers_enabled"],["Leather satchel","satchel_enabled"],["Gardening apron","apron_enabled"]]: _toggle(pages[3],item[0],item[1])
	_color_buttons(pages[3],[["Straw hat","hat_color"],["Ribbons","ribbon_color"],["Leather & boots","leather_color"],["Flower accents","flower_color"]])
	_label(pages[4],"Choose your surroundings. Your appearance stays with you.",15)
	stage_choice = OptionButton.new()
	stage_choice.name = "StagePicker"
	for scene in Rooms.SCENES: stage_choice.add_item(scene.title)
	stage_choice.item_selected.connect(func(index: int) -> void: workshop.select_stage(Rooms.SCENES[index].id))
	pages[4].add_child(stage_choice)
	_label(pages[4],"French cottage and Waterfall terrace are available offline. Further approved rooms are awaiting clean stage art and integration.",14)
	_build_color_editor(body)
	footer = _panel("PreviewControls")
	var preview_buttons := HBoxContainer.new()
	footer.add_child(preview_buttons)
	_button(preview_buttons,"↶",workshop.rotate_by.bind(-.35)).tooltip_text = "Rotate left"
	_button(preview_buttons,"↷",workshop.rotate_by.bind(.35)).tooltip_text = "Rotate right"
	_button(preview_buttons,"−",workshop.zoom_by.bind(.3)).tooltip_text = "Zoom out"
	_button(preview_buttons,"+",workshop.zoom_by.bind(-.3)).tooltip_text = "Zoom in"
	_button(preview_buttons,"Reset view",workshop.reset_camera)
	_button(preview_buttons,"Idle / walk",func() -> void:
		workshop.preview_walk = not workshop.preview_walk
		workshop.character.set_motion(workshop.preview_walk))
	actions = _panel("SaveControls")
	var action_body := VBoxContainer.new()
	action_body.add_theme_constant_override("separation",6)
	actions.add_child(action_body)
	var action_row := HBoxContainer.new()
	action_body.add_child(action_row)
	_button(action_row,"Save look",workshop.save_look)
	_button(action_row,"Save & enter",workshop.enter_garden).tooltip_text = "Save this look and enter the garden"
	workshop.status = _label(action_body,"Your saved garden appearance. Drag the avatar to rotate; wheel to zoom.",13)
	workshop.status.custom_minimum_size.x = 240
	show_category(0)
	add_child(atelier)
	fitting.setup(self)
	resized.connect(_layout)
	call_deferred("_layout")

func _theme() -> Theme:
	var result := preload("res://features/garden_theme.gd").build()
	result.default_font_size = 16
	for type in ["Label","Button","OptionButton","CheckBox","LineEdit"]:
		result.set_color("font_color",type,INK)
		result.set_color("font_hover_color",type,Color.WHITE)
		result.set_color("font_pressed_color",type,INK)
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color(.13,.17,.105,.94)
	frame.border_color = GOLD
	frame.set_border_width_all(1)
	frame.set_corner_radius_all(9)
	frame.set_content_margin_all(14)
	result.set_stylebox("panel","PanelContainer",frame)
	return result

func _panel(title: String) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.name = title
	add_child(panel)
	return panel

func _label(parent: Node, text: String, font_size: int = 16) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size",font_size)
	parent.add_child(label)
	return label

func _button(parent: Node, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = 36
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(action)
	parent.add_child(button)
	return button

func _choice(parent: Node, title: String, key: String, values: Array, labels: Array) -> void:
	_label(parent,title)
	var choice := OptionButton.new()
	choice.name = key.to_pascal_case()
	for title_text in labels: choice.add_item(title_text)
	choice.set_meta("values",values)
	choice.item_selected.connect(func(index: int) -> void: workshop.change_value(key,values[index]))
	parent.add_child(choice)
	workshop.controls[key] = choice

func _toggle(parent: Node, title: String, key: String) -> void:
	var toggle := CheckBox.new()
	toggle.text = title
	toggle.toggled.connect(func(value: bool) -> void: workshop.change_value(key,value))
	parent.add_child(toggle)
	workshop.controls[key] = toggle

func _color_buttons(parent: Node, items: Array) -> void:
	for item in items:
		var key: String = item[1]
		var button := _button(parent,item[0],edit_color.bind(key,item[0]))
		button.name = key.to_pascal_case()
		workshop.controls[key] = button

func _build_appearance(parent: Node) -> void:
	_color_buttons(parent,[["Skin tone","skin_color"],["Eyes","eye_color"],["Brows & lashes","brow_color"],["Lips","lip_color"]])
	_toggle(parent,"Freckles","freckles_enabled")
	for item in [["Height","height",.9,1.1],["Body proportions","body_build",.88,1.15],["Face width","face_width",0,1],["Face length","face_length",0,1],["Nose shape","nose_size",0,1],["Eye size","eye_size",0,1],["Eye spacing","eye_spacing",0,1]]:
		_label(parent,item[0],14)
		var key: String = item[1]
		var slider := HSlider.new()
		slider.name = key.to_pascal_case()
		slider.min_value = item[2]
		slider.max_value = item[3]
		slider.step = .01
		slider.custom_minimum_size.y = 24
		slider.value_changed.connect(func(value: float) -> void: workshop.change_value(key,value))
		parent.add_child(slider)
		workshop.controls[key] = slider

func _build_color_editor(parent: Node) -> void:
	color_box = VBoxContainer.new()
	color_box.name = "InlineColorEditor"
	color_box.add_theme_constant_override("separation",8)
	parent.add_child(color_box)
	color_title = _label(color_box,"",20)
	var palette := GridContainer.new()
	palette.columns = 4
	color_box.add_child(palette)
	for index in 8:
		var button := _button(palette,"●",func() -> void: _apply_color(Color.html((SKIN if color_key == "skin_color" else COLORS)[index])))
		button.custom_minimum_size = Vector2(45,34)
		swatches.append(button)
	_label(color_box,"Custom color · RGB",14)
	for index in 3:
		var row := HBoxContainer.new()
		color_box.add_child(row)
		var channel := _label(row,["R","G","B"][index],14)
		channel.autowrap_mode = TextServer.AUTOWRAP_OFF
		channel.custom_minimum_size.x = 20
		var slider := HSlider.new()
		slider.max_value = 255
		slider.step = 1
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slider.custom_minimum_size.y = 24
		slider.value_changed.connect(func(_value: float) -> void:
			if palette_sync: return
			_apply_color(Color(rgb[0].value/255,rgb[1].value/255,rgb[2].value/255)))
		row.add_child(slider)
		rgb.append(slider)
	hex_field = LineEdit.new()
	hex_field.name = "CustomHex"
	hex_field.placeholder_text = "Hex color, e.g. 865a42"
	hex_field.max_length = 7
	hex_field.text_submitted.connect(func(text: String) -> void:
		if Color.html_is_valid(text): _apply_color(Color.html(text))
		else: workshop.status.text = "Use a hex color such as 865a42. The previous color has been kept.")
	color_box.add_child(hex_field)
	_button(color_box,"Done with color",func() -> void: color_box.hide(); pages[category_choice.selected].show())
	color_box.hide()

func edit_color(key: String, title: String) -> void:
	color_key = key
	color_title.text = title
	for page in pages: page.hide()
	color_box.show()
	var colors: Array = SKIN if key == "skin_color" else COLORS
	for index in swatches.size():
		var color := Color.html(colors[index])
		var swatch := StyleBoxFlat.new()
		swatch.bg_color = color
		swatch.border_color = GOLD
		swatch.set_border_width_all(1)
		swatch.set_corner_radius_all(5)
		for state in ["normal","hover","pressed"]: swatches[index].add_theme_stylebox_override(state,swatch)
		swatches[index].add_theme_color_override("font_color",Color.BLACK if color.get_luminance() > .4 else Color.WHITE)
		swatches[index].tooltip_text = "#"+colors[index]
	_sync_color()
	(context.get_node("ContextScroll") as ScrollContainer).scroll_vertical = 0

func _apply_color(color: Color) -> void:
	color.a = 1
	workshop.change_value(color_key,color.to_html())
	_sync_color()

func _sync_color() -> void:
	palette_sync = true
	var color := Color.html(workshop.look[color_key])
	for index in 3: rgb[index].value = [color.r,color.g,color.b][index]*255
	hex_field.text = color.to_html(false)
	palette_sync = false

func show_category(index: int) -> void:
	category_choice.select(index)
	for page_index in pages.size(): pages[page_index].visible = page_index == index
	for button_index in category_buttons.size(): category_buttons[button_index].button_pressed = button_index == index
	if color_box != null: color_box.hide()
	if context != null: (context.get_node("ContextScroll") as ScrollContainer).scroll_vertical = 0

func sync_appearance(look: Dictionary) -> void:
	for key in workshop.controls:
		var control = workshop.controls[key]
		if control is CheckBox: control.button_pressed = look[key]
		elif control is HSlider: control.value = look[key]
		elif control is OptionButton: control.select(control.get_meta("values").find(look[key]))
	if color_box.visible: _sync_color()

func set_stage(scene: Dictionary) -> void:
	background.texture = load(scene.image)
	stage_title.text = scene.title+" · your look, your garden"
	for index in Rooms.SCENES.size():
		if Rooms.SCENES[index].id == scene.id: stage_choice.select(index)

func _layout() -> void:
	if header == null: return
	var area := get_viewport_rect().size
	var compact := area.x < 1050
	var right_width := 290.0 if area.x >= 800 else 246.0
	var left := 16.0 if compact else 242.0
	var right := area.x-right_width-16
	var bottom := area.y-140
	header.position = Vector2(16,12)
	header.size = Vector2(area.x-32,72)
	category_choice.visible = compact
	navigation.visible = not compact and not atelier.visible and not fitting.visible
	navigation.position = Vector2(16,100)
	navigation.size = Vector2(210,bottom-116)
	context.position = Vector2(right,100)
	context.size = Vector2(right_width,bottom-116)
	preview_root.position = Vector2(left,84)
	preview_root.size = Vector2(maxf(140,right-left-16),area.y-100)
	footer.position = Vector2(left,area.y-86)
	footer.size = Vector2(maxf(140,right-left-16),70)
	actions.position = Vector2(right,area.y-128)
	actions.size = Vector2(right_width,112)
