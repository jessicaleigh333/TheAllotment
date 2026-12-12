extends PanelContainer
const Store := preload("res://features/market/market_store.gd")
const Growth := Store.Growth
var world
var selected: Dictionary
var message: Label
var column := VBoxContainer.new()

func _ready() -> void:
	theme = preload("res://features/garden_theme.gd").build()
	add_child(column)
	position = Vector2(90,120)
	hide()

func pick(screen: Vector2) -> bool:
	hide()
	var camera: Camera3D = world.camera
	var best := INF
	var target: Node3D
	for root in world.market_garden.roots.values():
		for model in root.get_children():
			if not model.has_meta("growth_record"): continue
			var base: Vector3 = model.global_position
			if camera.is_position_behind(base): continue
			var top := base + Vector3.UP * float(model.current_growth_state.height)
			if camera.is_position_behind(top): continue
			var closest := Geometry2D.get_closest_point_to_segment(screen,camera.unproject_position(base),camera.unproject_position(top))
			var score := screen.distance_to(closest) + .001 * camera.global_position.distance_to(base)
			if score < minf(best,18):
				best = score
				target = model
	if target == null: return false
	selected = target.get_meta("placement_record").duplicate(true)
	display()
	return true

func button(title: String, action: Callable) -> void:
	var control := Button.new()
	control.text = title
	control.pressed.connect(action)
	column.add_child(control)

func display() -> void:
	for child in column.get_children():
		column.remove_child(child)
		child.queue_free()
	var species := Growth.species(selected.id)
	var item := Store.Catalog.by_id(species)
	var now := int(Time.get_unix_time_from_system())
	var state := Growth.state(species,Growth.age_days(selected,now))
	message = Label.new()
	message.text = "%s · %s\n%s · Water needs: %s" % [item.name,state.name,item.get("sun",""),item.get("water","See guide")]
	if selected.has("growth"):
		message.text += "\nPlanted %s UTC" % Time.get_date_string_from_unix_time(int(selected.growth.started_at))
	message.text += "\nLast watered: " + (Time.get_date_string_from_unix_time(int(selected.last_watered_at)) + " UTC" if selected.has("last_watered_at") else "no record")
	column.add_child(message)
	button("Water",apply_care.bind(false))
	if Store.Harvest.CROPS.has(species):
		var reason := Store.Harvest.status(selected,now)
		if reason.is_empty(): button("Harvest",apply_care.bind(true))
		else: message.text += "\n" + reason
	if selected.has("uid"):
		button("Transplant",transplant)
	button("Close",hide)
	reset_size()
	show()

func transplant() -> void:
	if world.market_garden.begin_transplant(selected):
		hide()
	else:
		message.text = "Unable to move this plant. Select it again."

func apply_care(harvesting: bool) -> void:
	# Market and vault can both write while the world exists. Never commit
	# the placement session's cached inventory or rely on a stale array index.
	var latest := Store.new()
	if not latest.readable:
		message.text = latest.last_error
		return
	for index in latest.data.placed.size():
		var record: Dictionary = latest.data.placed[index]
		if selected.has("uid"):
			if record.get("uid","") != selected.uid: continue
		elif record != selected: continue
		var ok := latest.harvest(index) if harvesting else latest.water(index)
		if not ok:
			message.text = latest.last_error
			return
		selected = latest.data.placed[index].duplicate(true)
		display()
		message.text += "\n" + ("Harvest added to Backpack" if harvesting else "Watering recorded")
		return
	message.text = "Planting changed. Select it again."
