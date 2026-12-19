extends SceneTree
const Rotator = preload("res://event_background_rotator.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var control := Rotator.new()
	control.shuffle = true
	control.fade_seconds = 0.0
	control.hold_seconds = 25.0
	root.add_child(control)
	var textures: Array[Texture2D] = []
	for color in [Color.RED, Color.GREEN, Color.BLUE]:
		var img := Image.create(4, 4, false, Image.FORMAT_RGBA8)
		img.fill(color)
		textures.append(ImageTexture.create_from_image(img))
	control.set_collection(textures)
	assert(control._front.texture != null)
	var previous: Texture2D = control._front.texture
	var seen: Dictionary = {previous: true}
	for i in range(2):
		control.advance()
		assert(control._front.texture != previous)
		previous = control._front.texture
		seen[previous] = true
	assert(seen.size() == 3)
	for i in range(20):
		control.advance()
		assert(control._front.texture != previous)
		previous = control._front.texture
	control.hide()
	assert(control._timer.is_stopped())
	control.show()
	assert(not control._timer.is_stopped())
	control.set_rotation_enabled(false)
	assert(control._timer.is_stopped())
	control.set_rotation_enabled(true)
	control.set_reduced_motion(true)
	assert(control._front.modulate.a == 1.0)
	var one: Array[Texture2D] = [textures[0], textures[0], null]
	control.set_collection(one)
	assert(control._pool.size() == 1 and control._timer.is_stopped())
	var empty: Array[Texture2D] = []
	control.set_collection(empty)
	assert(control._front.texture == null and control._timer.is_stopped())
	control.queue_free()
	print("PASS: shuffle cycle, no immediate repeat, visibility pause, rotation toggle, reduced motion, duplicate/null/single/empty handling")
	quit(0)
