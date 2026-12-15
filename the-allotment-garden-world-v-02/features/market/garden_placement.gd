extends Node
const Vines := preload("res://features/market/climbing_vines.gd")
const Stack := preload("res://features/market/stack_rules.gd")
const Picker := preload("res://features/market/stack_picker.gd")
const Boundary := preload("res://features/market/boundary_placement.gd")
const Growth := preload("res://features/market/plant_growth.gd")
const Store := preload("res://features/market/market_store.gd")
const Catalog := preload("res://features/market/catalog.gd")
const Model := preload("res://features/market/item_model.tscn")
const Terrain := preload("res://features/garden_editor/ground_cover/terrain_adapter.gd")
var world: Node3D
var garden: Node3D
var terrain
var store
var placed_root: Node3D
var ghost: Node3D
var active := false
var item_id := ""
var moving_uid := ""
var move_history: Array[Dictionary] = []
var move_cursor := 0
var undo_button: Button
var redo_button: Button
var grid_snap := false
var angle := 0.0
var candidate: Variant = null
var overlay: CanvasLayer
var hint: Label
var old_camera := {}
var area := "courtyard"
var areas := {}
var terrains := {}
var roots := {}
var ghost_materials: Array[StandardMaterial3D] = []
var ghost_valid := false
var ghost_shaders: Array[ShaderMaterial] = []
var growth_timer := 0.0
var stack_mode := false
var stack_button: Button
var candidate_elevation := 0.0
var candidate_supports: Array = []

const Apiary := preload("res://features/market/apiary.gd")
const STALL := Vector3(4.1,.125,11.28)
var hive
var stall: Node3D

func open_business(kind: String) -> bool:
	store = Store.new()
	if kind not in ["apiary","stall"] or store.data.get(kind,false): return false
	var location := Apiary.POSITION if kind=="apiary" else STALL
	var scope := "garden" if kind=="apiary" else "courtyard"
	for record in store.data.placed:
		if record.get("area","garden")!=scope: continue
		if Vector2(record.x-location.x,record.z-location.z).length()<Catalog.by_id(record.id).radius+(2.1 if kind=="stall" else .45):
			return store._fail("Move items away from the site first.")
	var next: Dictionary = store.data.duplicate(true)
	next[kind] = true
	if not store._commit(next): return false
	_restore_business()
	return true

func _restore_business() -> void:
	if store.data.get("apiary",false) and not is_instance_valid(hive):
		hive = Apiary.new()
		hive.garden = self
		areas.garden.add_child(hive)
	if store.data.get("stall",false) and not is_instance_valid(stall):
		stall = world._garden_art(areas.courtyard,"stall",STALL)
		stall.rotation.y = PI+PI/9
		preload("res://features/avatar/world_collisions.gd").install(stall)
		var sign := Label3D.new()
		sign.text = "My garden shop · Click to trade"
		sign.position.y = 2.8
		sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sign.pixel_size = .005
		sign.visibility_range_end = 18
		stall.add_child(sign)

var starters := {}
var starter_roots := {}
var beds: Array[Vector2] = []
var glasshouse := Vector2.INF

func _register_starters(scope: String) -> void:
	for child in areas[scope].get_children():
		if not child is Node3D: continue
		var point := Vector2(child.position.x,child.position.z)
		match child.get_meta("garden_asset",""):
			"bed": beds.append(point)
			"greenhouse": glasshouse = point
		if not child.has_meta("starter"): continue
		var uid := ("%s:%.3f:%.3f" % [scope,point.x,point.y]).sha256_text().left(24)
		starters[uid] = {"id":child.item_id,"uid":uid,"area":scope,"x":point.x,"z":point.y,
			"angle":0,"soil_y":child.position.y,"tint":child.blossom_tint.to_html(),
			"ground_y":terrains[scope].sample_height(point),"indoor":scope=="garden" and child.position.y>1,
			"growth":Growth.new_record(child.item_id,Time.get_unix_time_from_system())}
		areas[scope].remove_child(child)
		child.queue_free()

func _soil(id: String, point: Vector2, scope: String) -> Dictionary:
	var species := Growth.species(id)
	if species.is_empty(): return {}
	if scope=="courtyard" and species in ["cosmos","basil","daisy"]:
		for starter in starters.values():
			if not starter.has("pot") and starter.area=="courtyard" and point.distance_to(Vector2(starter.x,starter.z))<.14:
				return {"soil_y":starter.soil_y}
	if scope == "garden":
		var offset := (point-glasshouse).abs()
		if offset.x < 1.45 and offset.y < 1.9 and BASE_RADII.has(species):
			if offset.y < 1.32: return {"soil_y":terrains.garden.sample_height(point),"indoor":true}
			for i in 3:
				if point.distance_to(glasshouse+Vector2((i-1)*.8,-1.7)) < .12:
					return {"soil_y":1.06,"indoor":true}
		for center in beds:
			var local := (point-center).abs()
			if local.x < 1.38 and local.y < 1.52 and (BASE_RADII.has(species) or species in ["rose","lavender"]):
				return {"soil_y":.38}
	if species in ["basil","daisy","cosmos"]:
		for pot in store.data.placed:
			if Store.Designs.source(pot.id) == "planter" and pot.has("uid") and pot.get("area","garden")==scope and point.distance_to(Vector2(pot.x,pot.z)) < .16:
				return {"soil_y":Stack.bottom_y(pot)+Stack.size(pot.id).y*.86,"pot":pot.uid}
	return {}

func configure(target_world: Node3D) -> void:
	world = target_world
	areas = {"garden":world.get_node("Garden_01"),"courtyard":world.get_node("CircularCourtyard")}
	var garden_terrain := Terrain.new()
	garden_terrain.from_garden(areas.garden)
	terrains = {"garden":garden_terrain,"courtyard":preload("res://features/market/courtyard_terrain.gd").new(areas.courtyard)}
	for scope in areas:
		var root := Node3D.new()
		root.name = "PurchasedItems"
		areas[scope].add_child(root)
		roots[scope] = root
		starter_roots[scope] = Node3D.new()
		areas[scope].add_child(starter_roots[scope])
		_register_starters(scope)
	_select_area("courtyard")
	reload_items()

func _select_area(scope: String) -> void:
	area = scope
	garden = areas[scope]
	terrain = terrains[scope]
	placed_root = roots[scope]

func reload_items() -> void:
	store = Store.new()
	_restore_business()
	for root in roots.values()+starter_roots.values():
		for child in root.get_children():
			root.remove_child(child)
			child.queue_free()
	# Earlier planter meshes included flowers. Keep a selectable mature
	# specimen until it is moved or picked up. Never rewrite a save on load.
	for uid in starters.keys():
		if starters[uid].has("pot"): starters.erase(uid)
	for pot in store.data.placed:
		if pot.id!="planter" or not pot.has("uid") or pot.get("open_pot",false): continue
		var uid: String = ("flower:"+pot.uid).sha256_text().left(24)
		starters[uid] = {"id":"daisy","uid":uid,"area":pot.get("area","garden"),"pot":pot.uid,
			"x":pot.x,"z":pot.z,"angle":0,"ground_y":pot.get("ground_y",0),
			"soil_y":Stack.bottom_y(pot)+Stack.size(pot.id).y*.86,
			"growth":Growth.new_record("daisy",Time.get_unix_time_from_system())}
	var records: Array = store.data.placed.duplicate()
	for uid in starters:
		if not store.data.get("adopted",{}).has(uid): records.append(starters[uid])
	for placement in records:
		var scope: String = placement.get("area","garden")
		var point := Vector2(placement.x,placement.z)
		var item := Catalog.by_id(placement.id)
		if not placement.has("soil_y") and not _terrain_allowed(item,point,scope):
			# An edited footprint must not make an existing saved item disappear.
			if not item.has("template") or not is_finite(terrains[scope].sample_height(point)): continue
		var model := _model(placement.id)
		if not Growth.species(placement.id).is_empty():
			model.growth_age_days = Growth.age_days(placement,Time.get_unix_time_from_system())
			model.set_meta("growth_record",placement)
		model.position = Vector3(point.x,placement.get("soil_y",terrains[scope].sample_height(point)+Stack.elevation(placement)),point.y)
		if placement.has("tint"): model.blossom_tint = Color(placement.tint)
		model.rotation.y = placement.angle
		model.set_meta("placement_record",placement)
		var parent: Node3D = starter_roots[scope] if starters.has(placement.get("uid","")) else roots[scope]
		parent.add_child(model)
		preload("res://features/avatar/world_collisions.gd").install(model)

	refresh_vines()

func refresh_vines() -> void:
	Vines.refresh(roots,store.data.placed)

func _model(id: String) -> Node3D:
	var model := Model.instantiate()
	model.item_id = id
	return model

func begin(id: String, scope: String = "courtyard", preview_age: float = -1.0) -> bool:
	if active: finish()
	if not areas.has(scope): return false
	_select_area(scope)
	reload_items()
	if not store.ensure_placement_ids(func(record: Dictionary) -> float:
		return terrains[record.get("area","garden")].sample_height(Vector2(record.x,record.z))): return false
	if not store.readable or not Catalog.placeable(Catalog.by_id(id)): return false
	item_id = id
	stack_mode = Stack.Roman.SIZES.has(id)
	candidate_elevation = 0
	candidate_supports = []
	angle = 0
	old_camera = {"focus":world.focus,"distance":world.distance,"pitch":world.pitch,"orbit":world.orbit,"walking":world.walking_mode}
	world.set_walking_mode(false)
	world.ui_panel_open = true
	world.focus = garden.to_global(Vector3(0,.1,0) if area == "courtyard" else Vector3(0,.1,46))
	world.distance = 68 if area == "courtyard" else 33
	world.pitch = .95
	world.orbit = .2
	if Stack.Roman.SIZES.has(id):
		world.distance = 20
		world.focus = garden.to_global(Vector3(5,.4,9) if area == "courtyard" else Vector3(0,.4,46))
		for record in store.data.placed:
			if record.get("area","garden") == area and not Stack.top(record.id).is_empty():
				world.focus = garden.to_global(Vector3(record.x,Stack.top_y(record),record.z))
	world._update_camera()
	world.get_node("GameHUD").hide()
	ghost = _model(id)
	ghost.growth_age_days = preview_age
	ghost.set_meta("placement_preview",true)
	garden.add_child(ghost)
	ghost.hide()
	ghost_materials.clear()
	ghost_shaders.clear()
	for mesh in ghost.find_children("*","MeshInstance3D",true,false):
		if mesh.material_override is StandardMaterial3D:
			mesh.material_override = mesh.material_override.duplicate()
			mesh.material_override.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mesh.material_override.albedo_color.a = .5
			ghost_materials.append(mesh.material_override)
		else:
			var material := ShaderMaterial.new()
			material.shader = preload("res://assets/garden_art/placement_preview.gdshader")
			mesh.material_override = material
			ghost_shaders.append(material)
	_tint_ghost(false)
	active = true
	_build_overlay()
	return true

func begin_transplant(record: Dictionary) -> bool:
	if not record.has("uid") or Growth.species(record.id).is_empty(): return false
	if not begin(record.id,record.get("area","garden"),Growth.age_days(record,Time.get_unix_time_from_system())): return false
	for current in store.data.placed:
		if current.get("uid","") != record.uid or current.id != record.id: continue
		if Stack.elevation(current) != 0: break
		moving_uid = record.uid
		move_history = [current.duplicate(true)]
		move_cursor = 0
		angle = current.angle
		world.focus = garden.to_global(Vector3(current.x,current.ground_y,current.z))
		world.distance = 10
		world._update_camera()
		undo_button.show()
		redo_button.show()
		return true
	finish()
	return false

func _step_move(delta: int) -> void:
	var target := move_cursor + delta
	if target < 0 or target >= move_history.size(): return
	var record := move_history[target]
	if _move_plant(Vector2(record.x,record.z),record.angle,target):
		angle = record.angle

func _move_plant(point: Vector2, rotation: float, target: int = -1) -> bool:
	# Revalidate against disk, including any newer care or vault checkpoints.
	store = Store.new()
	if not store.readable or not allowed(item_id,point): return false
	var next: Dictionary = store.data.duplicate(true)
	for record in next.placed:
		if record.get("uid","") != moving_uid: continue
		if record.id != item_id or record.get("area","garden") != area or Stack.elevation(record) != 0: return false
		record.x = point.x
		record.z = point.y
		record.ground_y = terrain.sample_height(point)
		record.angle = rotation
		for key in ["soil_y","indoor","pot"]: record.erase(key)
		record.merge(_soil(item_id,point,area))
		if not store._commit(next): return false
		if target < 0:
			move_history.resize(move_cursor+1)
			move_history.append(record.duplicate(true))
			target = move_cursor+1
		move_cursor = target
		undo_button.disabled = move_cursor == 0
		redo_button.disabled = move_cursor == move_history.size()-1
		reload_items()
		return true
	return false

func _build_overlay() -> void:
	overlay = CanvasLayer.new()
	overlay.layer = 10
	add_child(overlay)
	var panel := PanelContainer.new()
	panel.theme = preload("res://features/garden_theme.gd").build()
	overlay.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	panel.offset_top = -100
	var column := VBoxContainer.new()
	panel.add_child(column)
	hint = Label.new()
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(hint)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(row)
	if Stack.can_stack(item_id):
		stack_button = Button.new()
		stack_button.custom_minimum_size = Vector2(150,44)
		stack_button.text = "Stack: on · T" if stack_mode else "Stack: off · T"
		stack_button.pressed.connect(_toggle_stack)
		row.add_child(stack_button)
	undo_button = Button.new()
	redo_button = Button.new()
	for button in [undo_button,redo_button]:
		button.text = "Undo" if button == undo_button else "Redo"
		button.disabled = true
		button.hide()
		button.pressed.connect(_step_move.bind(-1 if button == undo_button else 1))
		row.add_child(button)
	var grid := Button.new()
	grid.text = "Grid 10 cm"
	grid.toggle_mode = true
	grid.button_pressed = grid_snap
	grid.toggled.connect(func(on: bool) -> void: grid_snap = on)
	row.add_child(grid)
	for action in [["−5°",func() -> void: angle -= PI/36],["+5°",func() -> void: angle += PI/36],["Rotate · R",func() -> void: angle += PI/4],["View ↑",func() -> void: _raise_view(.75)],["View ↓",func() -> void: _raise_view(-.75)],["Done · Esc",finish]]:
		var button := Button.new()
		button.text = action[0]
		button.custom_minimum_size = Vector2(66,40)
		button.pressed.connect(action[1])
		row.add_child(button)

func _terrain_allowed(item: Dictionary, point: Vector2, scope: String = "") -> bool:
	if scope.is_empty(): scope = area
	var surface = terrains[scope]
	if not Catalog.placeable(item) or not surface.contains(point): return false
	var radius := float(item.radius)+.2
	if surface.has_method("fits") and not surface.fits(point,radius): return false
	var height: float = surface.sample_height(point)
	for i in range(16):
		var a := float(i)*TAU/16
		var edge := point+Vector2(cos(a),sin(a))*radius
		if not surface.contains(edge): return false
		if absf(surface.sample_height(edge)-height) > .06: return false
	return true

# Only soft borders may interleave. Keep full clearance against woody plants,
# paths, masonry, support structures and all other solid objects.
const BASE_RADII := {"sunflower":.09, "cosmos":.07, "daisy":.08, "basil":.09}

static func separation(a: Dictionary, b: Dictionary) -> float:
	var first: String = a.get("plant","")
	var second: String = b.get("plant","")
	if BASE_RADII.has(first) and BASE_RADII.has(second):
		return BASE_RADII[first] + BASE_RADII[second]
	return float(a.radius) + float(b.radius) + .15

func allowed(id: String, point: Vector2, elevation: float = 0.0, supports: Array = []) -> bool:
	var item := Catalog.by_id(id)
	if item.is_empty(): return false
	if area=="garden" and is_instance_valid(hive) and point.distance_to(Vector2(hive.position.x,hive.position.z))<item.radius+.45: return false
	if area=="courtyard" and is_instance_valid(stall) and point.distance_to(Vector2(STALL.x,STALL.z))<item.radius+2.1: return false
	var soil := _soil(id,point,area)
	if (soil.is_empty() and not _terrain_allowed(item,point)) or not is_finite(elevation) or elevation < 0 or elevation+Stack.size(id).y > Stack.MAX_HEIGHT: return false
	var bottom: float = soil.get("soil_y",terrain.sample_height(point)+elevation)
	for uid in starters:
		var starter: Dictionary = starters[uid]
		if starter.area == area and not store.data.get("adopted",{}).has(uid) and point.distance_to(Vector2(starter.x,starter.z)) < .18: return false
	if elevation > 0:
		var required := Stack.supports_for(id,point,angle,bottom,store.data.placed,area)
		var provided: Array = supports.duplicate()
		required.sort()
		provided.sort()
		if required.is_empty() or provided != required: return false
	elif not supports.is_empty(): return false
	var training := Vines.nearby_support(id,point,bottom,store.data.placed,area) if elevation == 0 else {}
	for placement in store.data.placed:
		if placement.get("area","garden") != area: continue
		if soil.has("pot") and placement.get("uid","")==soil.pot: continue
		if moving_uid != "" and placement.get("uid","") == moving_uid: continue
		if soil.has("pot") and placement.get("pot","")==soil.pot: return false
		if not training.is_empty() and training.uid == placement.get("uid",""): continue
		if Vines.is_vine(placement.id) and elevation == 0:
			var prospective := {"id":id,"x":point.x,"z":point.y,"angle":angle,"ground_y":bottom,"area":area,"uid":"candidate"}
			if not Vines.attachment(placement,[prospective]).is_empty(): continue
		var other := Catalog.by_id(placement.id)
		var other_bottom: float = placement.get("soil_y",terrain.sample_height(Vector2(placement.x,placement.z))+Stack.elevation(placement))
		if bottom >= other_bottom+Stack.size(placement.id).y-Stack.EPS or other_bottom >= bottom+Stack.size(id).y-Stack.EPS: continue
		if elevation > 0 or Stack.elevation(placement) > 0:
			if Stack.volume_overlap(id,point,angle,placement.id,Vector2(placement.x,placement.z),placement.angle): return false
		elif id in Boundary.IDS and placement.id in Boundary.IDS:
			if Boundary.overlap(id,point,angle,placement.id,Vector2(placement.x,placement.z),placement.angle): return false
		elif point.distance_to(Vector2(placement.x,placement.z)) < separation(item,other): return false
	return true

func place_at(point: Vector2, elevation: float = 0.0, supports: Array = []) -> bool:
	if not active: return false
	store = store.reopen()
	if not store.readable or not allowed(item_id,point,elevation,supports): return false
	if moving_uid != "": return _move_plant(point,angle)
	var ground: float = terrain.sample_height(point)
	if not store.place(item_id,point,angle,area,elevation,supports,ground,_soil(item_id,point,area)):
		hint.text = store.last_error
		return false
	var model := _model(item_id)
	if not Growth.species(item_id).is_empty():
		var record: Dictionary = store.data.placed[-1]
		model.growth_age_days = Growth.age_days(record,Time.get_unix_time_from_system())
		model.set_meta("growth_record",record)
	model.position = Vector3(point.x,store.data.placed[-1].get("soil_y",ground+elevation),point.y)
	model.rotation.y = angle
	model.set_meta("placement_record",store.data.placed[-1])
	placed_root.add_child(model)
	preload("res://features/avatar/world_collisions.gd").install(model)
	refresh_vines()
	if stack_mode:
		world.focus.y = garden.to_global(Vector3(point.x,ground+elevation+Stack.size(item_id).y,point.y)).y
		world._update_camera()
	return true

func _toggle_stack() -> void:
	stack_mode = not stack_mode
	if is_instance_valid(stack_button): stack_button.text = "Stack: on · T" if stack_mode else "Stack: off · T"

func _raise_view(amount: float) -> void:
	world.focus.y = clampf(world.focus.y+amount,0,Stack.MAX_HEIGHT)
	world._update_camera()

func _tint_ghost(valid: bool) -> void:
	ghost_valid = valid
	for material in ghost_shaders:
		material.set_shader_parameter("tint",Color(.4,.85,.5,.45) if valid else Color(.95,.3,.25,.45))
	for material in ghost_materials:
		material.albedo_color = Color(.4,.85,.5,.5) if valid else Color(.95,.3,.25,.5)

# Intersect the cursor ray with soil, not the floor behind an elevated rim.
func soil_cursor(screen: Vector2, ground: Variant) -> Variant:
	var species := Growth.species(item_id)
	if species.is_empty(): return ground
	var camera: Camera3D = world.camera
	var origin := garden.to_local(camera.project_ray_origin(screen))
	var ray := garden.global_basis.inverse()*camera.project_ray_normal(screen)
	if ray.y>=-.0001: return ground
	var levels: Array = [1.06,.38] if area=="garden" else [.85,.94]
	for record in store.data.placed:
		if record.get("area","garden")==area and Store.Designs.source(record.id)=="planter":
			var level := Stack.bottom_y(record)+Stack.size(record.id).y*.86
			if not levels.has(level): levels.append(level)
	levels.sort()
	levels.reverse()
	for level in levels:
		if origin.y<=level: continue
		var hit: Vector3 = origin+ray*((level-origin.y)/ray.y)
		var point := Vector2(hit.x,hit.z)
		var soil := _soil(item_id,point,area)
		if soil.is_empty() or not is_equal_approx(soil.soil_y,level): continue
		if soil.has("pot"):
			for record in store.data.placed:
				if record.get("uid","")==soil.pot: return Vector2(record.x,record.z)
		return point
	return ground

func _process(delta: float) -> void:
	growth_timer += delta
	if growth_timer >= 60:
		growth_timer = 0
		refresh_growth()
	if not active: return
	var move := Vector3(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)),0,float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W)))
	world.focus += move.limit_length(1.0).rotated(Vector3.UP,world.orbit)*delta*world.distance*.5
	world._update_camera()
	candidate_elevation = 0
	candidate_supports = []
	var picked := Picker.pick(world.camera,get_viewport().get_mouse_position(),garden,item_id,angle,store.data.placed,area,terrain.sample_height) if stack_mode else {}
	if not picked.is_empty():
		candidate = picked.point
		candidate_elevation = picked.elevation
		candidate_supports = picked.supports
		angle = picked.angle
	else:
		var screen := get_viewport().get_mouse_position()
		candidate = soil_cursor(screen,terrain.pick(world.camera,screen))
	if candidate != null and candidate_elevation == 0 and item_id in Boundary.IDS: candidate = Boundary.snap(item_id,candidate,angle,store.data.placed,area)
	if grid_snap and candidate != null and candidate_elevation == 0 and item_id not in Boundary.IDS:
		candidate = candidate.snapped(Vector2(.1,.1))
	ghost.visible = candidate != null
	var valid := candidate != null and allowed(item_id,candidate,candidate_elevation,candidate_supports)
	if valid != ghost_valid: _tint_ghost(valid)
	if candidate != null:
		ghost.position = Vector3(candidate.x,_soil(item_id,candidate,area).get("soil_y",terrain.sample_height(candidate)+candidate_elevation),candidate.y)
		ghost.rotation.y = angle
	var destination := "the inner circle" if area == "courtyard" else "Garden 01"
	hint.text = "%s · %s · %.2f m above ground\n%s · WASD: pan · Wheel: zoom" % [Catalog.by_id(item_id).name,"Stack" if stack_mode else "Ground",candidate_elevation,"Click to place in "+destination if valid else "Choose a supported top or open ground; keep routes clear"]
	if moving_uid != "": hint.text = "Transplant · Click to move · Done keeps changes" if valid else "Transplant · Choose open ground away from routes"
	if Vines.is_vine(item_id):
		var training := Vines.nearby_support(item_id,candidate,terrain.sample_height(candidate),store.data.placed,area) if candidate != null else {}
		hint.text += "\nWill climb "+str(Catalog.by_id(training.id).name)+" · real days and weeks" if not training.is_empty() else "\nPlant within 85 cm of a suitable post or trellis to climb"

func _unhandled_input(event: InputEvent) -> void:
	if not active: return
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_ESCAPE: finish()
		elif event.keycode == KEY_R: angle += PI/4
		elif event.keycode == KEY_T and Stack.can_stack(item_id): _toggle_stack()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if candidate != null: place_at(candidate,candidate_elevation,candidate_supports)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		world.distance = clampf(world.distance+(-3 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 3),8,130)
		get_viewport().set_input_as_handled()

func finish() -> void:
	if not active: return
	active = false
	moving_uid = ""
	move_history.clear()
	ghost.queue_free()
	overlay.queue_free()
	world.ui_panel_open = false
	world.get_node("GameHUD").show()
	world.set_walking_mode(old_camera.walking)
	world.focus = old_camera.focus
	world.distance = old_camera.distance
	world.pitch = old_camera.pitch
	world.orbit = old_camera.orbit
	world._update_camera()

func refresh_growth(now: float = -1.0) -> void:
	var real_clock := now < 0
	if now < 0: now = Time.get_unix_time_from_system()
	for root in roots.values()+starter_roots.values():
		for model in root.get_children():
			if not model.has_meta("growth_record"): continue
			var record: Dictionary = model.get_meta("growth_record")
			var age := maxf(model.growth_age_days,Growth.age_days(record,now))
			if real_clock and record.has("growth"):
				record.growth.observed_age_days = maxf(float(record.growth.observed_age_days),age)
			if absf(age-model.growth_age_days) > .0005: model.rebuild(age)

	refresh_vines()

func save_growth_progress() -> bool:
	# Preserve the greatest observed age on normal exit, without overwriting shop changes.
	var latest := Store.new()
	if not latest.readable: return false
	var next: Dictionary = latest.data.duplicate(true)
	var changed := false
	var now := Time.get_unix_time_from_system()
	var observed := {}
	for root in roots.values()+starter_roots.values():
		if not is_instance_valid(root): continue
		for model in root.get_children():
			if not model.has_meta("growth_record"): continue
			var local_record: Dictionary = model.get_meta("growth_record")
			if local_record.has("growth"): observed[_growth_key(local_record)] = local_record.growth.observed_age_days
	for record in next.placed:
		if not record.has("growth"): continue
		var age := maxf(Growth.age_days(record,now),float(observed.get(_growth_key(record),0)))
		if age > float(record.growth.observed_age_days):
			record.growth.observed_age_days = age
			changed = true
	return latest._commit(next) if changed else true

func _exit_tree() -> void:
	save_growth_progress()

func _growth_key(record: Dictionary) -> String:
	return "%s|%s|%s|%s|%s" % [record.id,record.get("area","garden"),record.x,record.z,record.growth.started_at]
