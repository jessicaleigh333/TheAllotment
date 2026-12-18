extends Control
## Original leaf-script: a vertical stem with five possible leaf/bud marks.
## Every rune is distinct and is paired with a deterministic two-digit code.
var codes := PackedInt32Array()
const CELL := Vector2(30, 55)
const PAD := 12.0
const INK := Color("#b9d3a1")
const VEIN := Color("#526b49")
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
			_draw_leaf(o + Vector2(0, y), side)

## The original attachment, outer tip, stem, bit positions and code mapping
## are unchanged. Only the silhouette and engraved veins are refined.
static func leaf_outline(side: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	var curves := [
		[Vector2(0, 5), Vector2(3, 6), Vector2(8.5, 6), Vector2(9.6, 2.2)],
		[Vector2(9.6, 2.2), Vector2(10, 0.8), Vector2(9.7, -1.5), Vector2(10, -3)],
		[Vector2(10, -3), Vector2(8.2, -2.1), Vector2(5.1, -3), Vector2(3, -1.1)],
		[Vector2(3, -1.1), Vector2(0.9, 0.8), Vector2(1.5, 3.2), Vector2(0, 5)]
	]
	for curve in curves:
		for step in range(9):
			var t := float(step) / 8.0
			var a: Vector2 = curve[0]
			var p: Vector2 = a.bezier_interpolate(curve[1], curve[2], curve[3], t)
			points.append(Vector2(p.x * side, p.y))
	return points

func _draw_leaf(origin: Vector2, side: float) -> void:
	var points := leaf_outline(side)
	for i in points.size():
		points[i] += origin
	draw_colored_polygon(points, INK)
	draw_polyline(points, INK, 0.6, true)
	# Delicate curved midrib and two tiny secondary veins.
	var midrib := PackedVector2Array()
	for step in range(9):
		var t := float(step) / 8.0
		var p := Vector2(1.4, 4.0).bezier_interpolate(Vector2(4.5, 3.0), Vector2(7.8, 0.5), Vector2(9.3, -2.0), t)
		midrib.append(origin + Vector2(p.x * side, p.y))
	draw_polyline(midrib, VEIN, 0.65, true)
	draw_line(origin + Vector2(4.5 * side, 2.5), origin + Vector2(4.6 * side, -0.5), VEIN, 0.55, true)
	draw_line(origin + Vector2(6.4 * side, 1.4), origin + Vector2(8.0 * side, 2.1), VEIN, 0.55, true)
