extends Node
## Coordinates the scoped surface store, UI, live terrain preview and commands.
const Store := preload("res://features/garden_editor/ground_cover/surface_store.gd")
const Adapter := preload("res://features/garden_editor/ground_cover/terrain_adapter.gd")
const PanelScene := preload("res://features/garden_editor/screen.tscn")
const DayNight := preload("res://features/garden_editor/day_night.gd")
var sculpt
var sculpt_ui
var water_preview: Dictionary = {}
var water_preview_drawn := false
var sculpt_mode := false
var sculpt_timer := 0.0
var sculpt_status_until := 0
var world: Node3D
var garden: Node3D
var store
var terrain
var panel
var ui_layer: CanvasLayer
var clock
var active := false
var painting := false
var last_point: Variant = null
var pending: Array[Vector2] = []
var cursor_point: Variant = null
var ghost: MeshInstance3D
var old_focus := Vector3.ZERO
var old_distance := 390.0
var old_pitch := 1.05
var old_orbit := 0.75
var restore_camera := true
var save_loaded_ok := true
var status_prefix := "Local demo garden • "

func configure(target_world: Node3D, target_garden: Node3D, context: String, actor: String, owner: String, seed: int = 0) -> void:
	world = target_world
	garden = target_garden
	terrain = Adapter.new()
	terrain.from_garden(garden)
	if garden.has_node("GroundCovers"):
		store = garden.get_node("GroundCovers")
	else:
		store = Store.new()
		store.name = "GroundCovers"
		garden.add_child(store)
	store.configure(context, owner, actor, seed, terrain.bounds, terrain.contains, terrain.sample_height, terrain.obstacles)
	sculpt = preload("res://features/garden_editor/terrain/sculpt.gd").new()
	sculpt.name = "TerrainSculpt"
	garden.add_child(sculpt)
	sculpt.configure(garden,terrain,store)
	terrain.sculpt = sculpt
	store.sculpt = sculpt
	sculpt.protected = _sculpt_point_allowed
	_setup_interface()
	sculpt_ui = preload("res://features/garden_editor/terrain/panel.gd").new()
	ui_layer.add_child(sculpt_ui)
	sculpt_ui.action.connect(_sculpt_action)
	sculpt_ui.hide()
	sculpt.changed.connect(func() -> void:
		if save_loaded_ok and not store.save_to(): sculpt_ui.set_status(store.last_error))
	var switch := Button.new()
	switch.text = "Terrain & Water"
	switch.pressed.connect(func() -> void: _set_sculpt_mode(true))
	panel.scroll.get_child(0).add_child(switch)
	switch.get_parent().move_child(switch,0)
	clock = world.get_node_or_null("DayNightCycle")
	if clock == null:
		clock = DayNight.new()
		clock.name = "DayNightCycle"
		world.add_child(clock)
		clock.configure(world)
	clock.register_catalog(store.catalog)
	clock.phase_changed.connect(func(_amount: float) -> void:
		if panel != null: panel.refresh_previews()
	)
	if FileAccess.file_exists(store.default_save_path()):
		if not store.load_from():
			save_loaded_ok = false
			panel.set_status(store.last_error)
	store.operation_committed.connect(func(_operation: Dictionary) -> void:
		if save_loaded_ok and not store.save_to(): panel.set_status(store.last_error))

func configure_demo(target_world: Node3D, demo_store, terrain_adapter) -> void:
	world = target_world
	garden = demo_store.get_parent()
	store = demo_store
	terrain = terrain_adapter
	restore_camera = false
	status_prefix = "Demo workshop • "
	_setup_interface()
	clock = world.get_node("DayNightCycle")
	clock.register_catalog(store.catalog)
	clock.phase_changed.connect(func(_amount: float) -> void: panel.refresh_previews())

func _setup_interface() -> void:
	ui_layer = CanvasLayer.new()
	ui_layer.layer = 3
	add_child(ui_layer)
	panel = PanelScene.instantiate()
	ui_layer.add_child(panel)
	panel.setup(store.catalog)
	panel.close_requested.connect(close)
	panel.tool_changed.connect(func(_tool: String) -> void: cancel_pending())
	panel.action_requested.connect(_action)
	panel.night_changed.connect(func(amount: float) -> void: clock.set_night_amount(amount))
	ghost = MeshInstance3D.new()
	ghost.name = "GroundCoverPreview"
	ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	garden.add_child(ghost)
	ghost.hide()
	ui_layer.hide()
	store.changed.connect(func() -> void: _show_status())

func open() -> void:
	if active: return
	active = true
	old_focus = world.focus
	old_distance = world.distance
	old_pitch = world.pitch
	old_orbit = world.orbit
	if restore_camera:
		world.focus = garden.to_global(Vector3(0, 0.1, 68))
		world.distance = 62.0
		world.pitch = 1.15
		world.orbit = garden.rotation.y + 0.45
	world.ui_panel_open = false
	world.dragging = false
	if world.has_node("GameHUD"): world.get_node("GameHUD").hide()
	ui_layer.show()
	panel.night_slider.set_value_no_signal(clock.night_amount)
	_show_status()

func close() -> void:
	if sculpt_mode: _set_sculpt_mode(false)
	cancel_pending()
	active = false
	ui_layer.hide()
	ghost.hide()
	world.dragging = false
	if restore_camera:
		world.focus = old_focus
		world.distance = old_distance
		world.pitch = old_pitch
		world.orbit = old_orbit
	if world.has_node("GameHUD"): world.get_node("GameHUD").show()
	if world.has_method("on_ground_editor_closed"): world.on_ground_editor_closed()

func _show_status(extra: String = "") -> void:
	if not store.can_edit():
		panel.set_status("Read-only garden • only the owner can change surfaces.")
		return
	var hint: String = {"paint": "Drag to paint", "erase": "Drag to erase", "recolor": "Drag over a surface to recolor it", "line": "Click a start and an end", "curve": "Click points; Enter to finish", "circle": "Click center and edge", "rectangle": "Click opposite corners", "sample": "Click a placed surface to copy it"}[panel.current_tool]
	panel.set_status(status_prefix + hint + " • Right-drag / WASD to explore • " + (extra if not extra.is_empty() else "%d m² covered" % roundi(store.cells.size() * Store.CELL_SIZE * Store.CELL_SIZE)))

func _pointer_on_ui(point: Vector2 = Vector2(-1, -1)) -> bool:
	if point == Vector2(-1, -1): point = get_viewport().get_mouse_position()
	if sculpt_mode: return sculpt_ui.pointer_on_ui(point)
	return point.y < 60 or point.y > get_viewport().get_visible_rect().size.y - 50 or panel.sidebar.get_global_rect().has_point(point)

func _pick(screen_point: Vector2) -> Variant:
	return terrain.pick(world.camera, screen_point)

func _process(_delta: float) -> void:
	if not active: return
	if sculpt_mode:
		_process_sculpt(_delta)
		return
	if _pointer_on_ui():
		ghost.hide()
		return
	cursor_point = _pick(get_viewport().get_mouse_position())
	if cursor_point == null or not terrain.contains(cursor_point):
		ghost.hide()
		return
	_render_preview()

func _input(event: InputEvent) -> void:
	# Observe release before GUI handling, so ending a terrain stroke over the
	# sidebar commits it without depending on OS mouse-state polling.
	if active and painting and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		painting = false
		last_point = null
		if sculpt_mode:
			sculpt.commit_stroke()
		else: store.commit_stroke()

func _unhandled_input(event: InputEvent) -> void:
	if not active: return
	if sculpt_mode:
		_sculpt_input(event)
		return
	var focus := get_viewport().gui_get_focus_owner()
	if focus is LineEdit and event is InputEventKey: return
	if event is InputEventKey and event.pressed:
		if event.ctrl_pressed and event.keycode == KEY_Z:
			_action("redo" if event.shift_pressed else "undo")
			get_viewport().set_input_as_handled()
		elif event.ctrl_pressed and event.keycode == KEY_Y:
			_action("redo")
			get_viewport().set_input_as_handled()
		elif event.ctrl_pressed and event.keycode == KEY_S:
			_action("save")
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
			finish_curve()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_ESCAPE:
			if painting or not pending.is_empty(): cancel_pending()
			else: close()
			get_viewport().set_input_as_handled()
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and not _pointer_on_ui(event.position):
			var point = _pick(event.position)
			if point != null and terrain.contains(point): _click(point)
		elif not event.pressed and painting:
			painting = false
			store.commit_stroke()
			last_point = null
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and painting:
		if _pointer_on_ui(event.position):
			last_point = null
			return
		var point = _pick(event.position)
		if point != null and terrain.contains(point):
			var points: Array = [point] if last_point == null else [last_point, point]
			store.apply_shape({"type": "brush" if points.size() == 1 else "line", "points": points, "width": panel.brush_size}, panel.style, panel.current_tool)
			last_point = point
		get_viewport().set_input_as_handled()

func _click(point: Vector2) -> void:
	get_viewport().gui_release_focus()
	if panel.current_tool == "sample":
		var style: Dictionary = store.sample_style(point)
		if not style.is_empty(): panel.select_style(style)
		return
	if not store.can_edit():
		_show_status()
		return
	if panel.current_tool in ["paint", "erase", "recolor"]:
		painting = store.begin_stroke()
		last_point = point
		store.apply_shape({"type": "brush", "points": [point], "width": panel.brush_size}, panel.style, panel.current_tool)
	else:
		pending.append(point)
		if panel.current_tool != "curve" and pending.size() == 2:
			_commit_shape({"type": panel.current_tool, "points": Array(pending), "width": panel.pathway_width})
			pending.clear()
		else: _show_status("%d control points • click to continue" % pending.size())

func _curve_points(points: Array[Vector2]) -> Array:
	if points.size() < 2: return Array(points)
	var curve := Curve2D.new()
	curve.bake_interval = 0.35
	for i in range(points.size()):
		var previous := points[maxi(0, i - 1)]
		var next := points[mini(points.size() - 1, i + 1)]
		var tangent := (next - previous) / 6.0
		curve.add_point(points[i], -tangent, tangent)
	return Array(curve.get_baked_points())

func finish_curve() -> void:
	if panel.current_tool != "curve" or pending.size() < 2:
		_show_status("Add at least two curve points first.")
		return
	_commit_shape({"type": "curve", "points": _curve_points(pending), "width": panel.pathway_width})
	pending.clear()

func _commit_shape(shape: Dictionary) -> void:
	var count: int = store.apply_shape(shape, panel.style, "paint", panel.border_settings())
	_show_status("Placed %d m²" % roundi(count * Store.CELL_SIZE * Store.CELL_SIZE) if store.last_error.is_empty() else store.last_error)

func cancel_pending() -> void:
	painting = false
	last_point = null
	pending.clear()
	if store != null: store.cancel_stroke()
	if ghost != null: ghost.hide()

func _action(action: String) -> void:
	if action == "finish_curve":
		finish_curve()
		return
	cancel_pending()
	match action:
		"undo": store.undo(); _show_status("Undo")
		"redo": store.redo(); _show_status("Redo")
		"save": _show_status("Landscaping saved." if store.save_to() else store.last_error)
		"load": _show_status("Saved landscaping restored." if store.load_from() else store.last_error)
		"demo":
			get_tree().change_scene_to_file("res://staging/ground_cover_demo.tscn")

func _render_preview() -> void:
	var polygon := PackedVector2Array()
	var radius: float = panel.brush_size / 2.0
	var tool: String = panel.current_tool
	if tool in ["line", "curve", "rectangle", "circle"] and not pending.is_empty():
		if tool == "rectangle":
			var a: Vector2 = pending[0]
			var b: Vector2 = cursor_point
			polygon = PackedVector2Array([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)])
		elif tool == "circle":
			radius = pending[0].distance_to(cursor_point)
			for i in range(48): polygon.append(pending[0] + Vector2.from_angle(float(i) * TAU / 48) * radius)
		else:
			var points: Array[Vector2] = pending.duplicate()
			points.append(cursor_point)
			var path: Array = _curve_points(points) if tool == "curve" else Array(points)
			_render_path_preview(path, panel.pathway_width / 2.0)
			return
	else:
		for i in range(48): polygon.append(cursor_point + Vector2.from_angle(float(i) * TAU / 48) * radius)
	var indices := Geometry2D.triangulate_polygon(polygon)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_normal(Vector3.UP)
	surface.set_color(Color(0, 0, 0, 0))
	var added := false
	for i in range(0, indices.size(), 3):
		var tri := [polygon[indices[i]], polygon[indices[i + 1]], polygon[indices[i + 2]]]
		if not _preview_triangle_allowed(tri): continue
		for point in tri:
			surface.set_uv(point)
			surface.add_vertex(Vector3(point.x, terrain.sample_height(point) + 0.06, point.y))
		added = true
	_finish_preview(surface, added)

func _preview_triangle_allowed(points: Array) -> bool:
	for point in points:
		if not terrain.contains(point): return false
	return true

func _render_path_preview(path: Array, width: float) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_normal(Vector3.UP)
	surface.set_color(Color(0, 0, 0, 0))
	var added := false
	for i in range(path.size() - 1):
		var a: Vector2 = path[i]
		var b: Vector2 = path[i + 1]
		var direction := (b - a).normalized().orthogonal() * width
		var points := [a + direction, a - direction, b - direction, a + direction, b - direction, b + direction]
		if not _preview_triangle_allowed(points): continue
		for point in points:
			surface.set_uv(point)
			surface.add_vertex(Vector3(point.x, terrain.sample_height(point) + 0.06, point.y))
		added = true
	_finish_preview(surface, added)

func _finish_preview(surface: SurfaceTool, added: bool) -> void:
	if not added:
		ghost.hide()
		return
	ghost.mesh = surface.commit()
	var material: ShaderMaterial = store.catalog.material_for(panel.style).duplicate()
	material.set_shader_parameter("preview_opacity", 0.58)
	ghost.material_override = material
	ghost.show()

func _sculpt_point_allowed(p: Vector2) -> bool:
	if not save_loaded_ok: return false
	# Painting and placed contents stay fixed: the first slice deliberately
	# requires retrieval/erasure before regrading. No silent plant relocation.
	for x in range(-2,3):
		for z in range(-2,3):
			if not store.sample_style(p+Vector2(x,z)*.5).is_empty(): return false
	var market = world.get("market_garden")
	if market!=null:
		for record in market.store.data.placed:
			if record.get("area","garden")!="garden": continue
			var item: Dictionary = preload("res://features/market/catalog.gd").by_id(record.id)
			if p.distance_to(Vector2(record.x,record.z))<float(item.radius)+2.0: return false
		if is_instance_valid(market.hive) and p.distance_to(Vector2(market.hive.position.x,market.hive.position.z))<4: return false
	# Do not raise terrain through the player while the camera is editing.
	if is_instance_valid(world.get("player")):
		var pos: Vector3 = garden.to_local(world.player.global_position)
		if p.distance_to(Vector2(pos.x,pos.z))<2: return false
	return true

func _set_sculpt_mode(value: bool) -> void:
	cancel_pending()
	if sculpt!=null: sculpt.cancel_stroke()
	water_preview_drawn=false
	water_preview.clear()
	if sculpt_ui!=null: sculpt_ui.apply_water.disabled=true
	sculpt_mode = value
	panel.visible = not value
	sculpt_ui.visible = value
	if value: sculpt_ui.set_status("Drag to sculpt • metres • edges, paths and occupied areas protected")

func _sculpt_action(action: String) -> void:
	sculpt_status_until = Time.get_ticks_msec()+3000
	painting = false
	sculpt.cancel_stroke()
	if action=="apply_water":
		var ok: bool=sculpt.ponds.apply_preview(water_preview)
		sculpt_ui.set_status("Pond updated • Undo available" if ok else sculpt.ponds.last_error)
		water_preview_drawn=false
		water_preview.clear()
		sculpt_ui.apply_water.disabled=true
		ghost.hide()
		return
	water_preview_drawn=false
	water_preview.clear()
	sculpt_ui.apply_water.disabled=true
	match action:
		"surfaces": _set_sculpt_mode(false)
		"close": close()
		"undo":
			sculpt.undo()
			sculpt_ui.set_status(sculpt.last_error if not sculpt.last_error.is_empty() else "Terrain undo")
		"redo":
			sculpt.redo()
			sculpt_ui.set_status(sculpt.last_error if not sculpt.last_error.is_empty() else "Terrain redo")
		"save": sculpt_ui.set_status("Landscaping saved" if save_loaded_ok and store.save_to() else store.last_error)
		"cancel": sculpt_ui.set_status("Current stroke cancelled")

func _sculpt_input(event: InputEvent) -> void:
	var focus := get_viewport().gui_get_focus_owner()
	if focus is LineEdit or focus is SpinBox: return
	if event is InputEventKey and event.pressed:
		if event.keycode==KEY_ESCAPE:
			if painting or not water_preview.is_empty(): _sculpt_action("cancel")
			else: _set_sculpt_mode(false)
		elif event.ctrl_pressed and event.keycode==KEY_Z: _sculpt_action("redo" if event.shift_pressed else "undo")
		elif event.ctrl_pressed and event.keycode==KEY_Y: _sculpt_action("redo")
		elif event.ctrl_pressed and event.keycode==KEY_S: _sculpt_action("save")
		else: return
		get_viewport().set_input_as_handled()
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed and not _pointer_on_ui(event.position):
		var point = _pick(event.position)
		water_preview_drawn=false
		if point!=null and sculpt_ui.tool in ["fill","drain"]:
			if sculpt_ui.tool=="fill":
				water_preview=sculpt.ponds.preview(point,sculpt_ui.water_level.value)
			else:
				var id: String=sculpt.ponds.at(point)
				water_preview={"action":"drain","id":id,"record":sculpt.ponds.record_by_id(id),"region":sculpt.ponds.regions.get(id,{})} if not id.is_empty() else {}
			sculpt_ui.apply_water.disabled=water_preview.is_empty()
			sculpt_status_until=Time.get_ticks_msec()+5000
			sculpt_ui.set_status("Preview ready • Apply to confirm or Cancel" if not water_preview.is_empty() else sculpt.ponds.last_error if sculpt_ui.tool=="fill" else "Select a filled pond to drain")
		elif point!=null:
			painting = sculpt.begin_stroke()
			sculpt_timer = .1
		get_viewport().set_input_as_handled()

func _process_sculpt(delta: float) -> void:
	if not water_preview.is_empty() and water_preview.has("region"):
		if water_preview_drawn:
			ghost.show()
			return
		water_preview_drawn=true
		ghost.mesh=sculpt.ponds.mesh_for(water_preview.region,float(water_preview.record.level))
		var preview_material:=StandardMaterial3D.new()
		preview_material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		preview_material.albedo_color=Color(.3,.85,.8,.45) if water_preview.action=="fill" else Color(.9,.65,.3,.4)
		preview_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		preview_material.cull_mode=BaseMaterial3D.CULL_DISABLED
		ghost.material_override=preview_material
		ghost.show()
		return
	if _pointer_on_ui():
		last_point = null
		ghost.hide()
		return
	cursor_point = _pick(get_viewport().get_mouse_position())
	if cursor_point==null:
		ghost.hide()
		return
	sculpt_timer += delta
	if painting and sculpt_timer>=.1:
		var start: Vector2 = cursor_point if last_point==null else last_point
		var steps := clampi(ceili(start.distance_to(cursor_point)/maxf(.4,sculpt_ui.radius.value*.4)),1,8)
		for i in range(steps):
			sculpt.dab(start.lerp(cursor_point,float(i+1)/steps),sculpt_ui.radius.value,sculpt_ui.strength.value,.1/steps,sculpt_ui.tool,sculpt_ui.water_level.value-sculpt_ui.depth.value if sculpt_ui.tool=="dig" else sculpt_ui.level.value)
		last_point = cursor_point
		sculpt.flush()
		sculpt_timer=0
		if not sculpt.last_error.is_empty():
			sculpt_ui.set_status(sculpt.last_error)
			sculpt_status_until = Time.get_ticks_msec()+3000
	elif Time.get_ticks_msec()>=sculpt_status_until:
		sculpt_ui.set_status("Elevation %.2f m • drag to %s • Ctrl+Z undo" % [terrain.sample_height(cursor_point),sculpt_ui.tool])
	# A thin, terrain-following outline stays visible without world lighting changes.
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	for i in range(64):
		for index in [i,i+1]:
			var p: Vector2 = cursor_point+Vector2.from_angle(index*TAU/64)*sculpt_ui.radius.value
			var y: float = terrain.sample_height(p)
			mesh.surface_add_vertex(Vector3(p.x,y+.09 if is_finite(y) else .19,p.y))
	mesh.surface_end()
	ghost.mesh=mesh
	var material := StandardMaterial3D.new()
	material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color=Color("e6c880")
	ghost.material_override=material
	ghost.show()
