extends SceneTree
const SCREEN = preload("translator.tscn")
func _initialize() -> void:
	call_deferred("_verify")
func _verify() -> void:
	var ui = SCREEN.instantiate()
	root.add_child(ui)
	await process_frame
	var failed := false
	var canvas = preload("rune_canvas.gd")
	var right: PackedVector2Array = canvas.leaf_outline(1.0)
	var left: PackedVector2Array = canvas.leaf_outline(-1.0)
	if right.size() != 36 or right.size() != left.size() or right[0] != Vector2(0, 5) or right[17] != Vector2(10, -3):
		failed = true
	for i in right.size():
		if not right[i].is_equal_approx(Vector2(-left[i].x, left[i].y)) or right[i].x < -0.01 or right[i].x > 10.01 or right[i].y < -3.01 or right[i].y > 6.01:
			failed = true
	var phrase := "nature is complex. many causes are possible. we observe, learn and share evidence. we welcome correction."
	var translated: String = ui.result.text
	var rune_text: String = ui.codes_field.text
	if translated != "natur essa intrava. multa causan essan potera. ivae liven, discela en miren evida. ivae aveli emenda." or rune_text.is_empty() or ui.runes.codes.is_empty():
		failed = true
	ui.mode.select(1)
	ui.source.text = translated
	ui._translate()
	if ui.result.text != phrase:
		failed = true
	ui.mode.select(2)
	ui.source.text = rune_text
	ui._translate()
	if ui.result.text != phrase:
		failed = true
	ui.source.text = "99"
	ui._translate()
	if not ui.result.text.is_empty() or not ui.codes_field.text.is_empty() or not ui.runes.codes.is_empty():
		failed = true
	await process_frame
	print("GardenScript actual translator scene roundtrip and stale-output clearing: ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)
