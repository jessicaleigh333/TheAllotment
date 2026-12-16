extends SceneTree
const SCREEN = preload("translator.tscn")
func _initialize() -> void:
	call_deferred("_verify")
func _verify() -> void:
	var ui = SCREEN.instantiate()
	root.add_child(ui)
	await process_frame
	var failed := false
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
