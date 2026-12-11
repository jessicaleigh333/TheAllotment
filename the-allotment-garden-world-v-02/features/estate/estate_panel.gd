extends CanvasLayer
## Local estate controls; intentionally separate from any verified economy.
var world
var box: VBoxContainer
var message := ""

func configure(target: Node3D) -> void:
	world = target
	layer = 18
	var backdrop := ColorRect.new()
	backdrop.color = Color(.04, .09, .05, .88)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(750, 600)
	center.add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]: margin.add_theme_constant_override("margin_" + side, 16)
	panel.add_child(margin)
	box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	margin.add_child(box)
	hide()

func open() -> void:
	world.ui_panel_open = true
	_refresh()
	show()

func close() -> void:
	hide()
	world.ui_panel_open = false

func _label(value: String, size: int = 16) -> void:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", size)
	box.add_child(label)

func _button(row: Node, title: String, action: Callable, enabled: bool = true) -> void:
	var button := Button.new()
	button.text = title
	button.disabled = not enabled
	button.custom_minimum_size.y = 32
	button.pressed.connect(action)
	row.add_child(button)

func _refresh() -> void:
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()
	_label("THE ALLOTMENT · Your private estate", 24)
	_label("Explore all nine gardens. Choose one free starting garden.")
	_label("Acquired gardens share your estate; growing continues while offline.", 14)
	if not world.estate.readable:
		_label(world.estate.last_error, 14)
		_button(box, "Explore · existing saves kept", close)
		return
	var started: bool = not world.estate.data.selected_starting_id.is_empty()
	_label("Local test Runes: %d · Land price: %d" % [world.estate.data.local_test_runes, world.estate.PARCEL_PRICE], 18)
	_label("Device-only test balance. No verified Runes, trading or global land rights.", 13)
	for index in range(1, 10):
		var row := HBoxContainer.new()
		box.add_child(row)
		var id := "Garden_%02d" % index
		var owned: bool = world.owns_estate_garden(index)
		var label := Label.new()
		label.text = "Garden %02d · %s" % [index, "Yours" if owned else "Available"]
		label.custom_minimum_size.x = 200
		row.add_child(label)
		_button(row, "Explore", func() -> void:
			close()
			world.explore_estate_garden(index))
		if owned:
			_button(row, "Landscape", func() -> void:
				world.selected_estate_garden = index
				close()
				world.open_ground_editor())
			var neighbor: int = wrapi(index, 0, 9) + 1
			if world.owns_estate_garden(neighbor):
				var removed: bool = world.is_estate_boundary_open(index, 1)
				_button(row, ("Restore" if removed else "Open") + " hedge → %02d" % neighbor, func() -> void:
					world.set_estate_boundary(index, not removed)
					message = world.estate.last_error
					_refresh())
		else:
			_button(row, "Acquire · %d test Runes" % world.estate.PARCEL_PRICE if started else "Choose free garden", func() -> void:
				var ok: bool = world.estate.acquire(id) if started else world.estate.select_starting(id)
				if ok: world.selected_estate_garden = index
				message = "Garden %02d is yours." % index if ok else world.estate.last_error
				_refresh())
	var actions := HBoxContainer.new()
	box.add_child(actions)
	_button(actions, "Add 100 local test Runes", func() -> void:
		world.estate.grant_test_runes(100)
		message = world.estate.last_error
		_refresh(), started)
	_button(actions, "Return to estate", close)
	_label(message if not message.is_empty() else "Use Shop / Backpack to plant and build in your acquired gardens.", 13)
