extends Control
const Store := preload("res://features/market/market_store.gd")
const Growth := Store.Growth
var world
var selected: Dictionary
var specimen: Node3D
var message: Label
const Status := preload("res://features/market/care/status.gd")
const Icon := preload("res://features/market/care/icon.gd")
var column := VBoxContainer.new()
var details := PanelContainer.new()
var icons: Dictionary = {}
var hover_label := Label.new()
var caption := Label.new()
var anchor := Vector2.ZERO
var refresh_timer := 0.0
var reduced_motion := false

func _ready() -> void:
	theme = preload("res://features/garden_theme.gd").build()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(details)
	var scroll:=ScrollContainer.new()
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	details.add_child(scroll)
	column.custom_minimum_size.x=314
	column.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.add_child(column)
	message=Label.new()
	message.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	message.custom_minimum_size.x=250
	message.add_theme_font_size_override("font_size",13)
	message.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(message)
	for label in [hover_label,caption,message]:
		label.mouse_filter=Control.MOUSE_FILTER_IGNORE
		label.add_theme_color_override("font_color",Color("f0dfb8"))
		label.add_theme_color_override("font_shadow_color",Color("172419"))
		label.add_theme_constant_override("shadow_offset_x",1)
		label.add_theme_constant_override("shadow_offset_y",2)
	for label in [hover_label,caption]: add_child(label)
	caption.add_theme_font_size_override("font_size",13)
	var settings:=ConfigFile.new()
	settings.load("user://title_settings.cfg")
	reduced_motion=settings.get_value("title","reduced_motion",false)
	details.hide()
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

func _resolve() -> bool:
	var latest:=Store.new()
	if not latest.readable: return false
	for record in latest.data.placed:
		if (selected.has("uid") and record.get("uid","")==selected.uid) or (not selected.has("uid") and record==selected):
			selected=record.duplicate(true)
			return true
	return false

func _switch_view(expanded_view: bool) -> void:
	details.visible=expanded_view
	for icon in icons.values(): icon.visible=not expanded_view
	caption.visible=not expanded_view
	hover_label.hide()
	message.visible=not expanded_view

func display() -> void:
	var focus_id: String="water"
	var previous_focus:=get_viewport().gui_get_focus_owner()
	for id in icons:
		if icons[id]==previous_focus: focus_id=id
	for icon in icons.values():
		remove_child(icon)
		icon.queue_free()
	icons.clear()
	if not _resolve():
		hide()
		return
	var climate:=Growth.conditions(selected,int(Time.get_unix_time_from_system()),world.get_node("GardenWeather").current_weather())
	_add_icon("water","Water",apply_care.bind(false),Status.water(climate))
	_add_icon("inspect","Inspect",expanded,Status.neutral())
	if selected.has("uid"): _add_icon("move","Move",transplant,Status.neutral())
	if _harvest_ready(): _add_icon("harvest","Harvest",apply_care.bind(true),Status.harvest(true))
	var choices:=icons.values()
	for i in range(choices.size()):
		var previous: Control=choices[posmod(i-1,choices.size())]
		var next: Control=choices[(i+1)%choices.size()]
		choices[i].focus_next=choices[i].get_path_to(next)
		choices[i].focus_previous=choices[i].get_path_to(previous)
		choices[i].focus_neighbor_left=choices[i].get_path_to(previous)
		choices[i].focus_neighbor_right=choices[i].get_path_to(next)
		choices[i].focus_neighbor_top=choices[i].get_path_to(previous)
		choices[i].focus_neighbor_bottom=choices[i].get_path_to(next)
	caption.text=Store.Catalog.by_id(selected.id).name
	message.text=""
	_switch_view(false)
	show()
	_layout()
	if icons.has(focus_id): icons[focus_id].grab_focus()
	else: icons.inspect.grab_focus()
	queue_redraw()

func _add_icon(id: String, word: String, action: Callable, state: Dictionary) -> void:
	var icon:=Icon.new()
	icon.kind=id; icon.word=word; icon.name=word
	add_child(icon)
	icon.set_status(state)
	icon.pressed.connect(action)
	icon.mouse_entered.connect(_label.bind(word,icon))
	icon.focus_entered.connect(_label.bind(word,icon))
	icon.mouse_exited.connect(func() -> void:
		if not icon.has_focus(): hover_label.hide())
	icon.focus_exited.connect(func() -> void:
		if not icon.is_hovered(): hover_label.hide())
	icons[id]=icon

func _label(word: String, icon: Control) -> void:
	hover_label.text=word
	hover_label.position=icon.position+Vector2((icon.size.x-hover_label.get_minimum_size().x)*.5,icon.size.y+3)
	hover_label.show()

func _harvest_ready() -> bool:
	var latest:=Store.new()
	if not latest.readable or not Store.Harvest.status(selected,int(Time.get_unix_time_from_system())).is_empty(): return false
	var species:=Growth.species(selected.id)
	return int(latest.data.get("harvest_stock",{}).get(species,0))+int(Store.Harvest.CROPS[species].quantity)<=999

func _process(delta: float) -> void:
	if not visible: return
	if not is_instance_valid(specimen):
		hide()
		return
	_layout()
	refresh_timer+=delta
	if refresh_timer<.5: return
	refresh_timer=0
	if not _resolve():
		hide()
		return
	if not details.visible:
		var ready:=_harvest_ready()
		if ready!=icons.has("harvest"):
			display()
			return
		var sample:=Growth.conditions(selected,int(Time.get_unix_time_from_system()),world.get_node("GardenWeather").current_weather())
		icons.water.set_status(Status.water(sample))

func _layout() -> void:
	var viewport:=get_viewport_rect().size
	var base:=Vector3.ZERO
	if is_instance_valid(specimen):
		base=specimen.global_position+Vector3.UP*.15
		if world.camera.is_position_behind(base):
			hide()
			return
		anchor=world.camera.unproject_position(base)
	else: anchor=viewport*.5
	if anchor.x<0 or anchor.y<0 or anchor.x>viewport.x or anchor.y>viewport.y:
		hide()
		return
	anchor.x=clampf(anchor.x,160,maxf(160,viewport.x-160))
	anchor.y=clampf(anchor.y,180,maxf(180,viewport.y-90))
	if anchor.y>viewport.y-260: anchor.x=minf(anchor.x,maxf(160,viewport.x-590))
	var offsets: Array=[Vector2(-96,-40),Vector2(-32,-92),Vector2(32,-92),Vector2(96,-40)] if icons.size()==4 else [Vector2(-72,-50),Vector2(0,-92),Vector2(72,-50)]
	var index:=0
	for icon in icons.values():
		icon.position=anchor+offsets[index]-icon.size*.5
		index+=1
	caption.position=anchor+Vector2(-caption.get_minimum_size().x*.5,8)
	message.position=anchor+Vector2(-125,30)
	details.size=Vector2(354,minf(600,viewport.y-100))
	details.position=Vector2(clampf(anchor.x+30,90,maxf(90,viewport.x-details.size.x-20)),clampf(anchor.y-180,70,maxf(70,viewport.y-details.size.y-20)))
	var focused:=get_viewport().gui_get_focus_owner()
	if focused in icons.values(): _label(focused.word,focused)
	queue_redraw()

func _draw() -> void:
	if not visible or details.visible: return
	draw_circle(anchor,4,Color("dac38d"),false,1.5,true)

func _input(event: InputEvent) -> void:
	if not visible: return
	if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
		hide()
		get_viewport().set_input_as_handled()
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		if details.visible and details.get_global_rect().has_point(event.position): return
		for icon in icons.values():
			if icon.visible and icon.get_global_rect().has_point(event.position): return
		hide()

func expanded() -> void:
	_switch_view(true)
	clear_column()
	var species := Growth.species(selected.id)
	var item := Store.Catalog.by_id(selected.id)
	var now := int(Time.get_unix_time_from_system())
	var state := Growth.state(species,Growth.age_days(selected,now))
	var description := Label.new()
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.custom_minimum_size.x = 340
	description.text = "%s · %s\n%s · Water needs: %s" % [item.name,state.name,item.get("sun",""),item.get("water","See guide")]
	if selected.has("growth"):
		description.text += "\nPlanted %s UTC" % Time.get_date_string_from_unix_time(int(selected.growth.started_at))
	description.text += "\nLast watered: " + (Time.get_date_string_from_unix_time(int(selected.last_watered_at)) + " UTC" if selected.has("last_watered_at") else "no record")
	var climate := Growth.conditions(selected,now,world.get_node("GardenWeather").current_weather())
	description.text += "\n%s · Estimated soil moisture %d%% · %s" % ["Greenhouse" if selected.get("indoor",false) else "Outdoor",climate.moisture,climate.status]
	description.text += "\nMoisture is an estimate. Suitability and waterlogging are unknown."
	column.add_child(description)
	button("Water",apply_care.bind(false))
	if Store.Harvest.CROPS.has(species):
		var reason := Store.Harvest.status(selected,now)
		if _harvest_ready(): button("Prune & harvest sprigs" if species=="basil" else "Harvest",apply_care.bind(true))
		else: description.text += "\n" + (reason if not reason.is_empty() else "Harvest stock is full.")
	if selected.has("uid"):
		button("Transplant",transplant)
	button("Botanical details",inspect)
	if selected.has("uid"): button("Return to Backpack…",confirm_return)
	button("Back to icons",display)
	button("Close",hide)
	_layout()
	show()

func inspect() -> void:
	_switch_view(true)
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
	_layout()

func confirm_return() -> void:
	_switch_view(true)
	clear_column()
	var warning := Label.new()
	warning.text = "Return this plant to the Backpack?\nGrowth pauses. Replanting starts a new\ncare record and harvest timer."
	column.add_child(warning)
	button("Cancel",display)
	button("Return to Backpack",return_plant)
	_layout()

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
	_notice(latest.last_error if latest.last_error else "Select this planting again.")

func water_drops() -> void:
	if reduced_motion or not is_instance_valid(specimen): return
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
		_notice("Unable to move this plant. Select it again.")

func apply_care(harvesting: bool) -> void:
	# Market and vault can both write while the world exists. Never commit
	# the placement session's cached inventory or rely on a stale array index.
	var latest := Store.new()
	if not latest.readable:
		_notice(latest.last_error)
		return
	for index in latest.data.placed.size():
		var record: Dictionary = latest.data.placed[index]
		if selected.has("uid"):
			if record.get("uid","") != selected.uid: continue
		elif record != selected: continue
		var ok := latest.harvest(index) if harvesting else latest.water(index)
		if not ok:
			_notice(latest.last_error)
			return
		selected = latest.data.placed[index].duplicate(true)
		if not harvesting: water_drops()
		display()
		message.text += "\n" + ("Harvest added to Backpack" if harvesting else "Watering recorded")
		return
	_notice("Planting changed. Select it again.")

func _notice(text: String) -> void:
	message.text=text
	if details.visible:
		var note:=column.get_node_or_null("CareNotice") as Label
		if note==null:
			note=Label.new()
			note.name="CareNotice"
			note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
			column.add_child(note)
		note.text=text
