extends Control
## Original leaf-script: a vertical stem with five possible leaf/bud marks.
## Every rune is distinct and is paired with a deterministic two-digit code.
var codes := PackedInt32Array()
const CELL := Vector2(30, 55)
const PAD := 12.0
const INK := Color("#b9d3a1")
func set_codes(value: PackedInt32Array) -> void:
	codes = value
	_refresh()
func _ready() -> void:
	resized.connect(_refresh)
	_refresh()
func _refresh() -> void:
	var columns := maxi(1, int((size.x - PAD * 2) / CELL.x))
	var rows := maxi(1, ceili(float(codes.size()) / columns))
	var desired := Vector2(0, rows * CELL.y + PAD * 2)
	if custom_minimum_size != desired:
		custom_minimum_size = desired
	queue_redraw()
func _draw() -> void:
	var columns := maxi(1, int((size.x - PAD * 2) / CELL.x))
	for i in codes.size():
		var code := codes[i]
		if code == 0:
			continue
		var o := Vector2(PAD + (i % columns) * CELL.x + 15, PAD + (i / columns) * CELL.y + 5)
		draw_line(o + Vector2(0, 1), o + Vector2(0, 39), INK, 1.8, true)
		draw_circle(o + Vector2(0, 40), 2.4, INK)
		for bit in 5:
			if (code & (1 << bit)) == 0:
				continue
			var y := 7.0 + (bit / 2) * 12.0
			var side := -1.0 if bit % 2 == 0 else 1.0
			var base := o + Vector2(0, y + 5)
			var tip := o + Vector2(side * 10, y - 3)
			draw_colored_polygon(PackedVector2Array([base, o + Vector2(side * 10, y + 4), tip, o + Vector2(side * 3, y - 2)]), INK)
