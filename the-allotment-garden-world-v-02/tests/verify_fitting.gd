extends SceneTree

func _initialize() -> void:
	call_deferred("check")

func check() -> void:
	var room = load("res://features/avatar/screen.tscn").instantiate()
	root.add_child(room)
	await process_frame
	await process_frame
	var ui = room.interface
	var original = room.look.duplicate(true)
	ui.show_category(2)
	ui.fit_button.pressed.emit()
	var fitting = ui.fitting
	assert(fitting.visible and not ui.preview_root.visible)
	for body in 2:
		fitting.options[body].pressed.emit()
		for look in 2:
			fitting.options[look+2].pressed.emit()
			assert(fitting.figure.texture == fitting.SAMPLES[body][look])
			assert(fitting.figure.texture.get_height() == 1080)
			assert(fitting.options[body].button_pressed and fitting.options[look+2].button_pressed)
			await process_frame
			if DisplayServer.get_name() != "headless" and body == 1 and look == 1:
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("user://fitting_room.png")
	fitting.close()
	assert(ui.preview_root.visible and ui.context.visible and ui.pages[2].visible)
	assert(room.look == original)
	print("FITTING ROOM OK")
	room.queue_free()
	await process_frame
	await process_frame
	quit()
