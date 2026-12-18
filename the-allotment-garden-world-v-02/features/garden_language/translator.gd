extends Control
const Language = preload("language.gd")
const RuneCanvas = preload("rune_canvas.gd")
var source: TextEdit
var result: TextEdit
var codes_field: TextEdit
var status: Label
var runes: Control
var mode: OptionButton
func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color("#15261e")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var outer := MarginContainer.new()
	outer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","right","top","bottom"]:
		outer.add_theme_constant_override("margin_" + side, 28)
	add_child(outer)
	var scroll := ScrollContainer.new()
	outer.add_child(scroll)
	var panel := VBoxContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_constant_override("separation", 12)
	scroll.add_child(panel)
	_label(panel, "GardenScript", 36)
	_label(panel, "The Allotment • Grove language • Edition " + Language.VERSION, 17)
	mode = OptionButton.new()
	mode.add_item("English → GardenScript")
	mode.add_item("GardenScript → English")
	mode.add_item("Rune codes → words")
	panel.add_child(mode)
	source = TextEdit.new()
	source.custom_minimum_size.y = 100
	source.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	source.placeholder_text = "hello friend. our garden is beautiful!"
	panel.add_child(source)
	var translate_button := Button.new()
	translate_button.text = "Translate"
	translate_button.pressed.connect(_translate)
	panel.add_child(translate_button)
	status = _label(panel, "", 15)
	result = TextEdit.new()
	result.editable = false
	result.custom_minimum_size.y = 75
	result.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	panel.add_child(result)
	_label(panel, "Leaf-script inscription", 20)
	runes = RuneCanvas.new()
	panel.add_child(runes)
	_label(panel, "Copyable rune codes", 16)
	codes_field = TextEdit.new()
	codes_field.editable = false
	codes_field.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	codes_field.custom_minimum_size.y = 65
	panel.add_child(codes_field)
	var words := _label(panel, "Vocabulary: " + ", ".join(PackedStringArray(Language.WORDS.keys())), 15)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	source.text = "nature is complex. many causes are possible. we observe, learn and share evidence. we welcome correction."
	_translate()
func _label(parent: Node, value: String, font: int) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", font)
	label.add_theme_color_override("font_color", Color("#e2d9bd"))
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	return label
func _translate() -> void:
	var text := source.text
	var translated: Dictionary
	var inscription := ""
	if mode.selected == 2:
		var decoded := Language.from_codes(text)
		if not decoded.ok:
			_error(decoded.error)
			return
		inscription = decoded.text
		translated = Language.translate(inscription, true)
	elif mode.selected == 1:
		inscription = text
		translated = Language.translate(text, true)
	else:
		translated = Language.translate(text)
		if translated.ok:
			inscription = translated.text
	if not translated.ok:
		_error(translated.error)
		return
	var encoded := Language.rune_codes(inscription)
	if not encoded.ok:
		_error(encoded.error)
		return
	result.text = translated.text
	runes.set_codes(encoded.codes)
	codes_field.text = Language.codes_text(encoded.codes)
	status.text = "Translated • inscription and codes match"
func _error(message: String) -> void:
	status.text = message
	result.text = ""
	codes_field.text = ""
	runes.set_codes(PackedInt32Array())
