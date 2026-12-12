extends RefCounted
const Model := preload("res://features/market/item_model.tscn")

static func build(id: String, age: float) -> SubViewportContainer:
	var container := SubViewportContainer.new()
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	container.custom_minimum_size = Vector2(140,125)
	container.stretch = true
	var view := SubViewport.new()
	view.size = Vector2i(160,140)
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	container.add_child(view)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = Color("c8c7a9")
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color("fff1d0")
	environment.environment.ambient_light_energy = .85
	view.add_child(environment)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50,-30,0)
	view.add_child(sun)
	var model := Model.instantiate()
	model.item_id = id
	model.growth_age_days = age
	view.add_child(model)
	# Nodes are not in the tree yet, so build on the next ready notification.
	view.ready.connect(func() -> void:
		var bounds: AABB = model.mesh_bounds()
		var span := maxf(.04,maxf(bounds.size.x,maxf(bounds.size.y,bounds.size.z)))
		var camera := Camera3D.new()
		camera.near = .001
		camera.fov = 40
		view.add_child(camera)
		camera.position = bounds.get_center()+Vector3(span*1.2,span*.7,span*1.2)
		camera.look_at(bounds.get_center())
	)
	return container
