extends SceneTree
func _initialize() -> void:
	call_deferred("check")

func check() -> void:
	var room = load("res://features/avatar/screen.tscn").instantiate()
	root.add_child(room)
	await process_frame
	await process_frame
	var ui = room.interface
	var form = ui.atelier
	var saved_room = ui.background.texture
	var original = room.look.duplicate(true)
	ui.human.pressed.emit()
	assert(ui.pages[0].visible)
	ui.unique.pressed.emit()
	await process_frame
	assert(form.visible and not ui.context.visible)
	assert(form.terrace.visible and form.terrace.texture.resource_path.ends_with('waterfall_terrace.jpg'))
	var example = form.example
	assert(not example.figure.find_children("*","MeshInstance3D",true,false).is_empty())
	assert(not example.get_global_rect().intersects(form.get_global_rect()))
	var spin := InputEventMouseButton.new()
	spin.button_index = MOUSE_BUTTON_LEFT
	spin.pressed = true
	spin.position = example.get_global_rect().get_center()
	root.push_input(spin,true)
	var drag := InputEventMouseMotion.new()
	drag.position = spin.position+Vector2(32,0)
	drag.relative = Vector2(32,0)
	drag.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(drag,true)
	spin.pressed = false
	root.push_input(spin,true)
	assert(absf(example.figure.rotation.y) > .1)
	example.figure.rotation.y = 0
	form.description.text = "  "
	assert(form.letter().is_empty())
	form.alias_field.text = "Aurel"
	form.description.text = "أزهار 🌱\n庭の友達 &bcc=somebody? #+ %\nvela mirel"
	form.details.text = "Je flotte."
	var draft: String = form.letter()
	var uri: String = form.email_uri(form.RECIPIENT,draft)
	assert(uri.begins_with("mailto:theallotment.atelier@gmail.com?subject="))
	assert(uri.count("&") == 1 and not uri.contains("#"))
	assert(uri.get_slice("&body=",1).uri_decode().replace("\r\n","\n")==draft)
	assert(form.email_uri("",draft)=="")
	assert(form.email_uri("atelier@example.invalid","花".repeat(600))=="")
	assert(not form.compose.disabled and form.feedback.text.contains(form.RECIPIENT))
	form.back.pressed.emit()
	assert(not form.terrace.visible and ui.background.texture == saved_room)
	assert(ui.context.visible and not form.visible and not example.visible and room.look == original)
	ui.unique.pressed.emit()
	assert(form.letter()==draft)
	var normal: Vector2 = ui.size
	for bounds in [Vector2(1024,720),Vector2(1600,900),Vector2(660,920)]:
		ui.size = bounds
		for f in 3: await process_frame
		assert(not example.get_global_rect().intersects(form.get_global_rect()))
		assert(form.get_global_rect().end.x <= ui.size.x)
		assert(form.get_global_rect().end.y <= ui.size.y)
		assert(form.letter() == draft)
	ui.size = normal
	for f in 3: await process_frame
	if OS.get_environment("ATELIER_PREVIEW")=="1":
		form.alias_field.text = "Aurel"
		form.description.text = "Vela mirel. I imagine a little copper gardener with a glasshouse for a heart. Please keep the fern growing inside."
		form.details.text = "I’d love to kneel beside the old roses and tend them with my hands."
		for frame in 8: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://Atelier-preview.png")
		form.alias_field.clear()
		form.description.clear()
		form.details.clear()
		form.alias_field.release_focus()
		for frame in 4: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://Atelier-Mosswick.png")
		form.close()
		for frame in 4: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://Atelier-choice.png")
	print("ATELIER OK")
	quit()
