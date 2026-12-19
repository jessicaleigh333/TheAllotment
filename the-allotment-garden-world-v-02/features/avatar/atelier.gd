extends PanelContainer
## The Atelier keeps a private, in-memory draft for this dressing-room visit.
const RECIPIENT := "theallotment.atelier@gmail.com"
const SUBJECT := "The Allotment - Unique gardener request"
const URI_LIMIT := 1800
var alias_field := LineEdit.new()
var description := TextEdit.new()
var details := TextEdit.new()
var feedback := Label.new()
var compose := Button.new()
var copy := Button.new()
var back := Button.new()
var previous: Array[Control] = []
var return_to: Button
var reading_font := SystemFont.new()
var example: Control
var terrace: TextureRect

func _ready() -> void:
	name = "Atelier"
	hide()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation",9)
	add_child(col)
	var row := HBoxContainer.new()
	col.add_child(row)
	reading_font.font_names = PackedStringArray(["Constantia", "Georgia", "Charter", "Noto Serif", "DejaVu Serif"])
	var calligraphy := SystemFont.new()
	calligraphy.font_names = PackedStringArray(["Gabriola", "Apple Chancery", "URW Chancery L", "Georgia", "Noto Serif"])
	var title_font := FontVariation.new()
	title_font.base_font = calligraphy
	title_font.opentype_features = {"ss07": 1, "calt": 1, "liga": 1}
	title_font.spacing_top = 14
	title_font.spacing_bottom = 14
	var heading := _label(row,"The Atelier",48)
	heading.add_theme_color_override("font_shadow_color",Color("201807"))
	heading.add_theme_constant_override("shadow_offset_y",2)
	back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	heading.add_theme_font_override("font",title_font)
	heading.autowrap_mode = TextServer.AUTOWRAP_OFF
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_theme_color_override("font_color",Color("f3d28c"))
	back.text = "Back to avatar"
	row.add_child(back)
	back.pressed.connect(close)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	col.add_child(scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation",9)
	scroll.add_child(body)
	_label(body,"Meet Mosswick, a porcelain gardener with a fern for a heart. Human or AI, tell us your idea in any language, including GardenScript.",17)
	_label(body,"Your garden name (optional)",18)
	alias_field.placeholder_text = "A name or an alias"
	alias_field.max_length = 80
	body.add_child(alias_field)
	_label(body,"How would you like to look? (required)",18)
	description.placeholder_text = "Tell us about your shape, colours, materials and the details that make you unique."
	_label_field(body,description,124)
	_label(body,"How do you move or tend your garden? (optional)",18)
	details.placeholder_text = "How do you hold tools, move around or show delight?"
	_label_field(body,details,82)
	var note := _label(body,"Leave out private details. We will see your email when you send. Drafts clear when you leave the dressing room.",16)
	note.add_theme_color_override("font_color",Color("ddc898"))
	col.add_child(HSeparator.new())
	feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	feedback.add_theme_font_override("font",reading_font)
	feedback.add_theme_font_size_override("font_size",16)
	col.add_child(feedback)
	var actions := HBoxContainer.new()
	col.add_child(actions)
	for button in [copy,compose]:
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size.y = 42
		actions.add_child(button)
	copy.text = "Copy request"
	compose.text = "Open email draft"
	compose.disabled = RECIPIENT.is_empty()
	compose.pressed.connect(_compose)
	copy.pressed.connect(_copy)
	for field in [alias_field,description,details]:
		field.text_direction = Control.TEXT_DIRECTION_AUTO
		var font := SystemFont.new()
		font.font_names = PackedStringArray(["Segoe UI","Noto Sans","Arial"])
		field.add_theme_font_override("font",font)
		field.add_theme_color_override("font_color",Color("fff6db"))
		field.add_theme_color_override("font_placeholder_color",Color("bbc6b6"))
		var style := StyleBoxFlat.new()
		style.bg_color = Color("142e26")
		style.set_corner_radius_all(5)
		style.set_content_margin_all(9)
		field.add_theme_stylebox_override("normal",style)
		field.text_changed.connect(_reset_hint)
	_reset_hint()
	get_parent().resized.connect(_layout)
	_layout()

func _reset_hint(_value: String = "") -> void:
	feedback.text = "Requests aren’t open yet. You can copy your draft to keep it." if RECIPIENT.is_empty() else "To %s  •  Review and send in your email app." % RECIPIENT

func _label(parent: Node, caption: String, pixels: int) -> Label:
	var label := Label.new()
	label.text = caption
	label.add_theme_constant_override("line_spacing",4)
	label.add_theme_font_override("font",reading_font)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size",pixels)
	parent.add_child(label)
	return label

func _label_field(parent: Node, field: TextEdit, height: int) -> void:
	field.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	field.custom_minimum_size.y = height
	field.context_menu_enabled = true
	parent.add_child(field)

func _layout() -> void:
	var area: Vector2 = get_parent().size
	var margin := 16.0
	var split := floorf(area.x*.5)
	if area.x >= 800:
		size = Vector2(area.x-split-margin,area.y-margin*2)
		position = Vector2(split,margin)
		if is_instance_valid(example):
			example.position = Vector2(0,margin)
			example.size = Vector2(split,area.y-margin*2)
	else:
		var top := clampf(area.y*.32,130,300)
		position = Vector2(margin,top)
		size = Vector2(area.x-2*margin,area.y-top-margin)
		if is_instance_valid(example):
			example.position = Vector2.ZERO
			example.size = Vector2(area.x,top)


func open(button: Button) -> void:
	if visible: return
	return_to = button
	var ui = get_parent()
	for part in [ui.header,ui.navigation,ui.context,ui.preview_root,ui.footer,ui.actions]:
		if part.visible:
			previous.append(part)
			part.hide()
	if not is_instance_valid(example):
		example = preload("res://features/avatar/mosswick_display.gd").new()
		ui.add_child(example)
		example.build(ui)
		# Overlay the selected room for this visit only. Never change the saved stage.
		terrace = TextureRect.new()
		terrace.name = "AtelierTerrace"
		terrace.mouse_filter = Control.MOUSE_FILTER_IGNORE
		terrace.texture = preload("res://assets/dressing_rooms/waterfall_terrace.jpg")
		terrace.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		terrace.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		var soft_focus := ShaderMaterial.new()
		soft_focus.shader = preload("res://features/avatar/atelier_terrace.gdshader")
		terrace.material = soft_focus
		terrace.add_child(preload("res://features/avatar/terrace_breeze.gd").new())
		terrace.hide()
		get_parent().add_child(terrace)
		get_parent().move_child(terrace,get_index())
		terrace.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	terrace.show()
	example.show()
	ui.workshop.dragging = false
	ui.workshop.touches.clear()
	show()
	_layout()
	alias_field.grab_focus()

func close() -> void:
	terrace.hide()
	example.hide()
	hide()
	for part in previous: part.show()
	previous.clear()
	get_parent()._layout()
	return_to.grab_focus()

func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()

func letter() -> String:
	var text := description.text.strip_edges()
	if text.is_empty(): return ""
	var parts := PackedStringArray(["The Allotment | Unique gardener request"])
	if not alias_field.text.strip_edges().is_empty():
		parts.append("Garden name\n"+alias_field.text.strip_edges())
	parts.append("Appearance\n"+text)
	if not details.text.strip_edges().is_empty():
		parts.append("Movement and gardening\n"+details.text.strip_edges())
	return "\n\n".join(parts)

static func email_uri(recipient: String, body: String) -> String:
	if recipient.is_empty() or body.is_empty(): return ""
	var prefix := "mailto:"+recipient+"?subject="+SUBJECT.uri_encode()
	var uri := prefix+"&body="+body.replace("\n","\r\n").uri_encode()
	return uri if uri.length() <= URI_LIMIT else ""

func _valid() -> bool:
	if not description.text.strip_edges().is_empty(): return true
	feedback.text = "Please describe how you’d like to look first."
	description.grab_focus()
	return false

func _compose() -> void:
	if RECIPIENT.is_empty() or not _valid(): return
	var uri := email_uri(RECIPIENT,letter())
	if uri.is_empty():
		feedback.text = "Long request? Copy it and paste into an email to "+RECIPIENT+"."
	elif OS.shell_open(uri) != OK:
		feedback.text = "Copy your request into an email to "+RECIPIENT+"."
	else:
		feedback.text = "Send in your email app. If no draft appears, copy your request to "+RECIPIENT+"."

func _copy() -> void:
	if not _valid(): return
	if not DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
		feedback.text = "Clipboard unavailable. Select your text to copy it manually."
		return
	DisplayServer.clipboard_set(letter())
	feedback.text = "Copied. Nothing has been sent." if RECIPIENT.is_empty() else "Copied. Paste into an email to "+RECIPIENT+"."
