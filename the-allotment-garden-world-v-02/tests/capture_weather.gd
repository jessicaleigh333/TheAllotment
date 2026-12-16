extends SceneTree
## Real Compatibility-renderer captures. Run with an OpenGL-capable display.
func _initialize() -> void:
	call_deferred("capture")

func frames(count: int) -> void:
	for i in count: await process_frame
	await RenderingServer.frame_post_draw

func capture() -> void:
	assert(DisplayServer.get_name()!="headless")
	root.size = Vector2i(1280,720)
	var world = load("res://main.tscn").instantiate()
	root.add_child(world)
	await frames(3)
	world.set_walking_mode(false)
	world.focus = Vector3(0,.5,13)
	world.distance = 12
	world.pitch = .18
	world.orbit = .1
	world._update_camera()
	world.garden_lighting.set_night_amount(0)
	var effects = world.weather_effects
	effects.set_preview("Clear")
	await frames(15)
	root.get_texture().get_image().save_png("user://weather-clear.png")
	effects.set_preview("Rain & wind")
	await create_timer(1.0).timeout
	await frames(10)
	var first := root.get_texture().get_image()
	assert(not first.is_empty())
	first.save_png("user://weather-rain.png")
	await create_timer(.25).timeout
	await frames(2)
	var second := root.get_texture().get_image()
	second.save_png("user://weather-rain-moving.png")
	assert(first.get_data()!=second.get_data(),"Rendered rain did not animate")
	world.get_node("GameHUD").weather_button.pressed.emit()
	await frames(5)
	root.get_texture().get_image().save_png("user://weather-panel.png")
	print("PASS actual Compatibility renders: clear/rain/moving rain/panel; no synthetic screenshots")
	world.free()
	quit()
