extends Control
## Isolated, in-memory preview only. No payment links, external requests, live QR,
## persistence, real wallet mutation, or production approval authority.
signal close_requested

const GardenTheme := preload("res://features/garden_theme.gd")
# Original artwork from the owner's approved French market concept; no payment data.
const ART := preload("res://features/economy/rune_art_kit.jpg")
const ART_REGIONS := [Rect2(0, 490, 555, 451), Rect2(557, 490, 557, 451), Rect2(1116, 490, 556, 451)]
const PACKS := [
	{"name": "A Little Seed", "cents": 100, "runes": 2},
	{"name": "Basket of Blooms", "cents": 500, "runes": 10},
	{"name": "Garden of Dreams", "cents": 2000, "runes": 40},
]
# Static non-payment QR encodes only plain text: THE ALLOTMENT - CHECKOUT DEMO ONLY - NO PAYMENT.
const DEMO_QR := [
	"111111101110111010101000101111111",
	"100000100110111110111000001000001",
	"101110100111001001110101101011101",
	"101110101011000011000111001011101",
	"101110101011010010010010001011101",
	"100000101001001101001011101000001",
	"111111101010101010101010101111111",
	"000000001010000000111010100000000",
	"100010111100111101100111011111001",
	"101010010001101111000100001101111",
	"010010101011011110101000000000000",
	"110010001000010100000010010001000",
	"100001101110110010010010011001011",
	"111111010101111001111000101111010",
	"010000101110001101101001100101101",
	"000010001001000111100101010000101",
	"010010101001101001110100110010111",
	"100100000011111110011001100001101",
	"100100100101000011011110011011011",
	"011100001100110011100101101000010",
	"001001100001001000111001100101001",
	"100010001010101011010110011000101",
	"001100100111111011110010010010011",
	"000100010000101000011100100111011",
	"110010101101001101000001111111101",
	"000000001000010111010110100011100",
	"111111101101011010101000101010000",
	"100000100110010010000011100010101",
	"101110101010100110010011111111110",
	"101110100010100001111101000001001",
	"101110100011110100001000011011100",
	"100000100111000110100110000100101",
	"111111101100001010111110101110111",
]
const STARTING_DEMO_RUNES := 500000
# Machine-local, never shipped in the public project or used to process payments.
const PRIVATE_PREVIEW_PATH := "user://private_rune_qr_preview.png"
var demo_balance := STARTING_DEMO_RUNES
var selected_pack := 0
var order: Dictionary = {}
var order_count := 0
var history: Array[Dictionary] = []
var owner_view := false
var private_preview_visible := false
var private_preview_path := PRIVATE_PREVIEW_PATH
var private_qr_texture: ImageTexture
var content: VBoxContainer
var balance_label: Label
var status_label: Label
var serif: SystemFont

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = GardenTheme.build()
	if FileAccess.file_exists(private_preview_path):
		var saved := Image.load_from_file(private_preview_path)
		if _valid_preview_image(saved):
			private_qr_texture = ImageTexture.create_from_image(saved)
	serif = SystemFont.new()
	serif.font_names = PackedStringArray(["Georgia", "DejaVu Serif"])
	var background := TextureRect.new()
	background.texture = _art_region(Rect2(0, 0, 1672, 488))
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_SCALE
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0.06, 0.10, 0.025, 0.22)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 12)
	margin.add_child(layout)
	var top_frame := PanelContainer.new()
	top_frame.add_theme_stylebox_override("panel", _frame(Color("20290fea")))
	layout.add_child(top_frame)
	var top := HBoxContainer.new()
	top_frame.add_child(top)
	var title := _label("The Allotment · Get Runes", 28)
	title.add_theme_font_override("font", serif)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	balance_label = _label("", 18)
	top.add_child(balance_label)
	top.add_child(_button("Return", func(): close_requested.emit()))
	var notice := _label("BETA SIMULATION · No money is accepted or transferred.", 15)
	notice.add_theme_color_override("font_shadow_color", Color("122015"))
	notice.add_theme_constant_override("shadow_offset_x", 1)
	notice.add_theme_constant_override("shadow_offset_y", 2)
	layout.add_child(notice)
	var nav := HBoxContainer.new()
	layout.add_child(nav)
	nav.add_child(_button("Player checkout", func(): owner_view = false; _render()))
	nav.add_child(_button("Steward’s Office (demo)", func(): owner_view = true; _render()))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	layout.add_child(scroll)
	content = VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(content)
	status_label = _label("", 14)
	layout.add_child(status_label)
	_render()

func _label(value: String, font_size := 16, ink := Color("fff0cb")) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", ink)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label

func _art_region(region: Rect2) -> AtlasTexture:
	var texture := AtlasTexture.new()
	texture.atlas = ART
	texture.region = region
	texture.filter_clip = true
	return texture

func _frame(fill: Color, selected := false) -> StyleBoxFlat:
	var frame := StyleBoxFlat.new()
	frame.bg_color = fill
	frame.border_color = Color("f4d58d") if selected else Color("d2ae6d")
	frame.set_border_width_all(2 if selected else 1)
	frame.set_corner_radius_all(9)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		frame.set_content_margin(side, 12.0)
	return frame

func _button(value: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = value
	button.custom_minimum_size.y = 40
	button.add_theme_font_override("font", serif)
	button.add_theme_font_size_override("font_size", 17)
	button.add_theme_stylebox_override("normal", _frame(Color("424e20")))
	button.add_theme_stylebox_override("hover", _frame(Color("53612a"), true))
	button.add_theme_stylebox_override("pressed", _frame(Color("69522e"), true))
	button.pressed.connect(action)
	return button

func _panel(parent: Node, selected := false) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _frame(Color("282f13f5"), selected))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 9)
	panel.add_child(box)
	return box

func _usd(cents: int) -> String:
	return "$%.2f" % (cents / 100.0)

func start_order(index: int) -> bool:
	if index < 0 or index >= PACKS.size() or _is_pending():
		return false
	var pack: Dictionary = PACKS[index]
	order_count += 1
	order = {"ref": "DEMO-%04d" % order_count, "cents": pack.cents,
		"runes": pack.runes, "status": "Awaiting simulated payment", "credited": false}
	return true

func _is_pending() -> bool:
	return order.get("status", "") in ["Awaiting simulated payment", "Submitted", "Held"]

func submit_order() -> bool:
	if order.get("status", "") != "Awaiting simulated payment":
		return false
	order.status = "Submitted"
	return true

func hold_order() -> bool:
	if order.get("status", "") != "Submitted":
		return false
	order.status = "Held"
	return true

func cancel_order() -> bool:
	if order.get("status", "") != "Awaiting simulated payment":
		return false
	order.status = "Cancelled"
	history.append(order.duplicate(true))
	return true

func decline_order() -> bool:
	if order.get("status", "") not in ["Submitted", "Held"]:
		return false
	order.status = "Declined"
	history.append(order.duplicate(true))
	return true

func approve_order(verified_cents: int) -> bool:
	if order.get("status", "") not in ["Submitted", "Held"] or order.get("credited", false):
		return false
	if verified_cents != order.cents:
		return false
	order.credited = true
	order.status = "Approved"
	demo_balance += int(order.runes)
	history.append(order.duplicate(true))
	return true

func _render() -> void:
	if content == null:
		return
	for child in content.get_children():
		content.remove_child(child)
		child.queue_free()
	balance_label.text = "%s demo Runes" % demo_balance
	status_label.text = "All amounts and balances on this screen are fictional. Package sizes shown are provisional."
	if owner_view:
		_render_steward()
	else:
		_render_player()

func _valid_preview_image(photo: Image) -> bool:
	return photo != null and not photo.is_empty() and photo.get_width() <= 4096 and photo.get_height() <= 4096

func load_private_preview_photo(path: String) -> bool:
	# Allow a local image only, and copy to user://, never res:// or Git.
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() > 12 * 1024 * 1024:
		return false
	file.close()
	var photo := Image.load_from_file(path)
	if not _valid_preview_image(photo):
		return false
	if photo.save_png(private_preview_path) != OK:
		return false
	private_qr_texture = ImageTexture.create_from_image(photo)
	return true

func _pick_private_preview_photo() -> void:
	var dialog := FileDialog.new()
	dialog.title = "Select your private QR photograph"
	dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.filters = PackedStringArray(["*.png, *.jpg, *.jpeg, *.webp ; Images"])
	add_child(dialog)
	dialog.file_selected.connect(func(path: String):
		if load_private_preview_photo(path):
			private_preview_visible = true
			_render()
		else:
			status_label.text = "Could not load the private photograph. No payment action was taken."
		dialog.queue_free())
	dialog.canceled.connect(dialog.queue_free)
	dialog.popup_centered_ratio(0.75)

func _center_text(value: String, font_size: int, gold := false) -> Label:
	var label := _label(value, font_size, Color("f4d58d") if gold else Color("fff0cb"))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", serif)
	return label

func _render_player() -> void:
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 12)
	content.add_child(columns)
	var packages := _panel(columns)
	packages.get_parent().size_flags_stretch_ratio = 2.0
	var heading := _label("Choose your Rune package", 26)
	heading.add_theme_font_override("font", serif)
	packages.add_child(heading)
	packages.add_child(_label("Choose a package to preview the total.", 15))
	var cards := HBoxContainer.new()
	cards.add_theme_constant_override("separation", 9)
	packages.add_child(cards)
	for index in range(PACKS.size()):
		var pack: Dictionary = PACKS[index]
		var card := _panel(cards, selected_pack == index)
		var picture := TextureRect.new()
		picture.texture = _art_region(ART_REGIONS[index])
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		picture.custom_minimum_size = Vector2(0, 155)
		card.add_child(picture)
		card.add_child(_center_text(pack.name, 18))
		card.add_child(_center_text("%d Runes" % pack.runes, 18))
		card.add_child(_center_text(_usd(pack.cents), 26, true))
		var button := _button("Selected" if selected_pack == index else "Choose", func():
			selected_pack = index
			_render())
		button.disabled = _is_pending()
		card.add_child(button)
	packages.add_child(_center_text("Illustrative package prices · subject to approval", 15))
	var pay := _panel(columns)
	pay.add_child(_center_text("Pay with Venmo", 26))
	pay.add_child(_center_text("The Allotment · demo checkout", 16))
	var qr := TextureRect.new()
	var pixels := Image.create(41, 41, false, Image.FORMAT_RGB8)
	pixels.fill(Color.WHITE)
	for y in range(DEMO_QR.size()):
		for x in range(DEMO_QR[y].length()):
			if DEMO_QR[y][x] == "1":
				pixels.set_pixel(x + 4, y + 4, Color.BLACK)
	var show_private := private_preview_visible and private_qr_texture != null
	qr.texture = private_qr_texture if show_private else ImageTexture.create_from_image(pixels)
	qr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	qr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	qr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	qr.custom_minimum_size = Vector2(180, 180)
	pay.add_child(qr)
	pay.add_child(_center_text("PRIVATE PHOTO PREVIEW · DO NOT PAY" if show_private else "Non-payment QR · demo message only", 14))
	var selected: Dictionary = PACKS[selected_pack]
	pay.add_child(_center_text("Selected: " + str(selected.name), 18))
	pay.add_child(_center_text("Order total  " + _usd(selected.cents), 24, true))
	pay.add_child(_label("Photo displayed for review only; do not send money. Live payments are disabled." if show_private else "No money is collected in this preview.", 14))
	if not _is_pending():
		pay.add_child(_button("Create simulated order", func(): start_order(selected_pack); _render()))
	if not order.is_empty():
		_order_details(pay, order)
		if order.status == "Awaiting simulated payment":
			pay.add_child(_button("Simulate payment submitted", func(): submit_order(); _render()))
			pay.add_child(_button("Cancel order", func(): cancel_order(); _render()))
		elif order.status in ["Submitted", "Held"]:
			pay.add_child(_label("Waiting for simulated Steward approval.", 15))
		elif order.status == "Approved":
			pay.add_child(_label("Demo credit complete · +%d Runes" % order.runes, 17))

func _order_details(parent: VBoxContainer, record: Dictionary) -> void:
	parent.add_child(_label("%s  ·  %s  ·  %d Runes" % [record.ref, _usd(record.cents), record.runes], 17))
	parent.add_child(_label("Status: " + str(record.status), 16))

func _render_steward() -> void:
	var box := _panel(content)
	box.add_child(_label("Steward’s Office · simulated approval", 24))
	box.add_child(_label("Demonstration role only. Production requires protected owner authentication and an authoritative ledger.", 15))
	box.add_child(_button("Load private QR photograph (this device only)", _pick_private_preview_photo))
	if private_qr_texture != null:
		box.add_child(_button("Show in my private preview" if not private_preview_visible else "Return to non-payment QR", func():
			private_preview_visible = not private_preview_visible
			_render()))
		box.add_child(_button("Remove private photograph", func():
			var err := DirAccess.remove_absolute(ProjectSettings.globalize_path(private_preview_path))
			if err == OK or err == ERR_DOES_NOT_EXIST:
				private_qr_texture = null
				private_preview_visible = false
				_render()
			else:
				status_label.text = "Could not remove the locally saved photo."))
	if order.is_empty():
		box.add_child(_label("No demo order. Create one in Player checkout.", 16))
	else:
		_order_details(box, order)
		if order.status in ["Submitted", "Held"]:
			var amount := SpinBox.new()
			amount.min_value = 0
			amount.max_value = 100000
			amount.step = 1
			amount.value = order.cents
			box.add_child(_label("Simulated received payment (cents)", 15))
			box.add_child(amount)
			box.add_child(_button("Verify amount & approve demo Runes", func():
				if approve_order(int(amount.value)):
					_render()
				else:
					status_label.text = "Amount mismatch or order not eligible. No Runes credited."))
			if order.status == "Submitted":
				box.add_child(_button("Hold for review", func(): hold_order(); _render()))
			box.add_child(_button("Decline", func(): decline_order(); _render()))
	var ledger := _panel(content)
	ledger.add_child(_label("Demo transaction history", 19))
	if history.is_empty():
		ledger.add_child(_label("No completed orders.", 15))
	for receipt in history:
		_order_details(ledger, receipt)
