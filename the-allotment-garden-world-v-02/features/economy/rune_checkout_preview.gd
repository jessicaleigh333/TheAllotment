extends Control
## Isolated, in-memory preview only. No payment links, external requests, live QR,
## persistence, real wallet mutation, or production approval authority.
signal close_requested

const GardenTheme := preload("res://features/garden_theme.gd")
const PACKS := [
	{"name": "A little seed", "cents": 100, "runes": 2},
	{"name": "A basket of blooms", "cents": 500, "runes": 10},
	{"name": "A garden of dreams", "cents": 2000, "runes": 40},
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
var demo_balance := STARTING_DEMO_RUNES
var selected_pack := 0
var order: Dictionary = {}
var order_count := 0
var history: Array[Dictionary] = []
var owner_view := false
var content: VBoxContainer
var balance_label: Label
var status_label: Label
var serif: SystemFont

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = GardenTheme.build()
	serif = SystemFont.new()
	serif.font_names = PackedStringArray(["Georgia", "DejaVu Serif"])
	var shade := ColorRect.new()
	shade.color = Color("17372d")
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
	var top := HBoxContainer.new()
	layout.add_child(top)
	var title := _label("The Allotment · Get Runes", 28)
	title.add_theme_font_override("font", serif)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	balance_label = _label("", 18)
	top.add_child(balance_label)
	top.add_child(_button("Return", func(): close_requested.emit()))
	layout.add_child(_label("BETA SIMULATION · No money is accepted or transferred.", 15))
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

func _button(value: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = value
	button.custom_minimum_size.y = 40
	button.pressed.connect(action)
	return button

func _panel(parent: Node, parchment := false) -> VBoxContainer:
	var panel := PanelContainer.new()
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color("eee0bd") if parchment else Color("243e33")
	frame.border_color = Color("b3975e")
	frame.set_border_width_all(1)
	frame.set_corner_radius_all(9)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		frame.set_content_margin(side, 18.0)
	panel.add_theme_stylebox_override("panel", frame)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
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

func _render_player() -> void:
	var ink := Color("354532")
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 12)
	content.add_child(columns)
	var box := _panel(columns, true)
	var heading := _label("Choose a Rune package", 24, ink)
	heading.add_theme_font_override("font", serif)
	box.add_child(heading)
	for index in range(PACKS.size()):
		var pack: Dictionary = PACKS[index]
		var button := _button("%s  ·  %d Runes  ·  %s%s" % [pack.name, pack.runes, _usd(pack.cents), "  ✓" if selected_pack == index else ""],
			func(): selected_pack = index; _render())
		button.disabled = _is_pending()
		box.add_child(button)
	var pay := _panel(columns)
	pay.add_child(_label("Venmo Business · The Allotment", 20))
	pay.add_child(_label("QR PAYMENT PREVIEW", 14))
	var qr := TextureRect.new()
	var pixels := Image.create(41, 41, false, Image.FORMAT_RGB8)
	pixels.fill(Color.WHITE)
	for y in range(DEMO_QR.size()):
		for x in range(DEMO_QR[y].length()):
			if DEMO_QR[y][x] == "1":
				pixels.set_pixel(x + 4, y + 4, Color.BLACK)
	qr.texture = ImageTexture.create_from_image(pixels)
	qr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	qr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	qr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	qr.custom_minimum_size = Vector2(205, 205)
	pay.add_child(qr)
	pay.add_child(_label("Scan this demo code to see a test message. It has no payment destination.", 14))
	pay.add_child(_label("Real QR hidden until the owner enables an authorized provider.", 14))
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
