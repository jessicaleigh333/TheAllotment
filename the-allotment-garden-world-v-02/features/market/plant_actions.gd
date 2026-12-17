extends PanelContainer
const Store := preload("res://features/market/market_store.gd")
const Growth := Store.Growth
var world
var selected: Dictionary
var specimen: Node3D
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
	for root in world.market_garden.roots.values()+world.market_garden.starter_roots.values():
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
	specimen = target
	selected = target.get_meta("placement_record").duplicate(true)
	if selected.has("uid"):
		var latest := Store.new()
		if world.market_garden.starters.has(selected.uid) and not latest.data.get("adopted",{}).has(selected.uid):
			if not latest.adopt(selected): return false
			world.market_garden.store = latest
		for record in latest.data.placed:
			if record.get("uid","") == selected.uid:
				selected = record
				break
	display()
	return true

func button(title: String, action: Callable) -> void:
	var control := Button.new()
	control.text = title
	control.pressed.connect(action)
	column.add_child(control)

func clear_column() -> void:
	for child in column.get_children():
		column.remove_child(child)
		child.queue_free()

func display() -> void:
	clear_column()
	var species := Growth.species(selected.id)
	var item := Store.Catalog.by_id(selected.id)
	var now := int(Time.get_unix_time_from_system())
	var state := Growth.state(species,Growth.age_days(selected,now))
	message = Label.new()
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.custom_minimum_size.x = 340
	message.text = "%s · %s\n%s · Water needs: %s" % [item.name,state.name,item.get("sun",""),item.get("water","See guide")]
	if selected.has("growth"):
		message.text += "\nPlanted %s UTC" % Time.get_date_string_from_unix_time(int(selected.growth.started_at))
	message.text += "\nLast watered: " + (Time.get_date_string_from_unix_time(int(selected.last_watered_at)) + " UTC" if selected.has("last_watered_at") else "no record")
	var climate := Growth.conditions(selected,now,world.get_node("GardenWeather").current_weather())
	message.text += "\n%s · Soil %d%% · %s" % ["Greenhouse" if selected.get("indoor",false) else "Outdoor",climate.moisture,climate.status]
	if Store.Soil.enabled():
		message.text += "\n"+Store.Soil.diagnostic(Store.new().data,str(selected.get("uid","")),now)
	column.add_child(message)
	button("Water",apply_care.bind(false))
	if Store.Harvest.CROPS.has(species):
		var reason := Store.Harvest.status(selected,now)
		if reason.is_empty(): button("Prune & harvest sprigs" if species=="basil" else "Harvest",apply_care.bind(true))
		else: message.text += "\n" + reason
	if selected.has("uid"):
		button("Transplant",transplant)
	button("Inspect",inspect)
	if selected.has("uid"): button("Return to Backpack…",confirm_return)
	button("Close",hide)
	reset_size()
	show()

func inspect() -> void:
	clear_column()
	var item := Store.Catalog.by_id(selected.id)
	var caption := Label.new()
	caption.text = item.name + "\n" + str(item.get("latin",""))
	column.add_child(caption)
	var portrait := preload("res://features/market/plant_portrait.gd").build(selected.id,Growth.age_days(selected,Time.get_unix_time_from_system()))
	portrait.custom_minimum_size = Vector2(280,240)
	column.add_child(portrait)
	var notes := Label.new()
	notes.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notes.text = item.get("description","")
	column.add_child(notes)
	button("Back to care",display)
	reset_size()

func confirm_return() -> void:
	clear_column()
	message = Label.new()
	message.text = "Return this plant to the Backpack?\nGrowth pauses. Replanting starts a new\ncare record and harvest timer."
	column.add_child(message)
	button("Cancel",display)
	button("Return to Backpack",return_plant)
	reset_size()

func return_plant() -> void:
	var latest := Store.new()
	if latest.readable and selected.has("uid"):
		for index in latest.data.placed.size():
			if latest.data.placed[index].get("uid","") != selected.uid: continue
			if latest.retrieve(index):
				world.market_garden.reload_items()
				hide()
				return
			break
	message.text = latest.last_error if latest.last_error else "Select this planting again."

func water_drops() -> void:
	if not is_instance_valid(specimen): return
	var mesh := SphereMesh.new()
	mesh.radius = .016
	mesh.height = .055
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color("75cef2")
	mesh.material = material
	for i in 12:
		var drop := MeshInstance3D.new()
		drop.mesh = mesh
		specimen.add_child(drop)
		drop.position = Vector3(.1*cos(i*2.4),.52,.1*sin(i*2.4))
		drop.visible = false
		var tween := drop.create_tween()
		tween.tween_interval(i*.045)
		tween.tween_callback(drop.show)
		tween.tween_property(drop,"position:y",.025,.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tween.tween_callback(drop.queue_free)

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
		if not harvesting: water_drops()
		display()
		message.text += "\n" + ("Harvest added to Backpack" if harvesting else "Watering recorded")
		return
	message.text = "Planting changed. Select it again."
