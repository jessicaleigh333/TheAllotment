extends Control
# Standalone UI kit preview; no live game API or inventory.
const DESTINATIONS := ["Garden", "Build & Landscape", "Market", "Backpack", "Field Guide", "Garden Diary", "Wardrobe", "Community", "Settings"]
var heading: Label
var instructions: Label
var details: PanelContainer
var search: LineEdit
var nav: ButtonGroup
var active_destination := "Garden"

func _ready() -> void:
	var root := VBoxContainer.new()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 16)
	var header := HBoxContainer.new()
	root.add_child(header)
	var back := Button.new()
	back.text = "Back to garden"
	header.add_child(back)
	back.pressed.connect(func(): _show_destination("Garden"))
	heading = Label.new()
	heading.theme_type_variation = "MenuHeading"
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(heading)
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(body)
	var rail := VBoxContainer.new()
	rail.custom_minimum_size.x = 220
	body.add_child(rail)
	nav = ButtonGroup.new()
	for title in DESTINATIONS:
		var btn := Button.new()
		btn.text = title
		btn.toggle_mode = true
		btn.button_group = nav
		rail.add_child(btn)
		btn.pressed.connect(_show_destination.bind(title))
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(content)
	instructions = Label.new()
	instructions.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(instructions)
	search = LineEdit.new()
	search.placeholder_text = "Search sample items"
	content.add_child(search)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(spacer)
	details = PanelContainer.new()
	details.theme_type_variation = "ParchmentPanel"
	details.custom_minimum_size.x = 280
	body.add_child(details)
	var info := VBoxContainer.new()
	details.add_child(info)
	var sample := Label.new()
	sample.theme_type_variation = "ParchmentLabel"
	sample.text = "Selected item"
	info.add_child(sample)
	var clear := Button.new()
	clear.text = "Clear selection"
	info.add_child(clear)
	clear.pressed.connect(func(): details.hide())
	var select_sample := Button.new()
	select_sample.text = "Preview a sample"
	content.add_child(select_sample)
	select_sample.pressed.connect(func(): details.show())
	_show_destination("Garden")
	if "--test-ui-kit" in OS.get_cmdline_user_args():
		_show_destination("Market")
		assert(heading.text == "Market")
		assert(search.visible)
		details.show()
		assert(details.visible)
		_show_destination("Field Guide")
		assert(not details.visible)
		_show_destination("Garden")
		assert(not search.visible)
		print("PASS: navigation, selection panel hiding, scoped search state")
		get_tree().quit(0)

func _show_destination(destination: String) -> void:
	active_destination = destination
	heading.text = destination
	instructions.text = "Standalone theme preview. Game data and actions must be wired to the existing Godot project."
	search.visible = destination in ["Market", "Backpack", "Field Guide"]
	search.clear()
	details.hide()
	for button in nav.get_buttons():
		button.set_pressed_no_signal(button.text == destination)
