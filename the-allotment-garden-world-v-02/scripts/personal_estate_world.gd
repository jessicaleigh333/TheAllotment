extends "res://scripts/courtyard_world.gd"
## Ownership overlay only: the original neighborhood geometry/art remain inherited.
const Estate := preload("res://features/estate/estate_store.gd")
var estate
var estate_mode := true
var selected_estate_garden := 1
var ground_editor_sessions := {}
var estate_panel

func _ready() -> void:
	estate = Estate.new()
	super._ready()
	if estate.readable and not estate.data.selected_starting_id.is_empty():
		selected_estate_garden = int(estate.data.selected_starting_id.trim_prefix("Garden_"))
	get_node("GardenWeather").neighborhood_name = "Your private estate"
	_apply_estate_boundaries()
	estate_panel = preload("res://features/estate/estate_panel.gd").new()
	add_child(estate_panel)
	estate_panel.configure(self)
	var button := Button.new()
	button.text = "Your estate · Land & boundaries"
	button.pressed.connect(estate_panel.open)
	exploration_button.get_parent().add_child(button)
	exploration_button.get_parent().offset_top -= 38
	if not estate.readable or estate.data.selected_starting_id.is_empty(): estate_panel.open()

func owns_estate_garden(index: int) -> bool:
	return estate != null and estate.readable and estate.owns("Garden_%02d" % index)

func can_edit_estate_area(scope: String) -> bool:
	if scope == "courtyard":
		return estate != null and estate.readable and not estate.data.selected_starting_id.is_empty()
	if scope == "garden": return owns_estate_garden(1)
	if scope.begins_with("garden_"): return owns_estate_garden(int(scope.trim_prefix("garden_")))
	return false

func is_estate_boundary_open(index: int, side: int) -> bool:
	var neighbor := wrapi(index + side - 1, 0, GARDEN_COUNT) + 1
	return owns_estate_garden(index) and owns_estate_garden(neighbor) and estate.boundary_removed("Garden_%02d" % index, "Garden_%02d" % neighbor)

func _apply_estate_boundaries() -> void:
	for index in range(1, GARDEN_COUNT + 1):
		var divider := get_node("Garden_%02d/SharedHedge" % index)
		var removed := is_estate_boundary_open(index, 1)
		divider.visible = not removed
		for shape in divider.find_children("*", "CollisionShape3D", true, false):
			shape.set_deferred("disabled", removed)

func set_estate_boundary(index: int, removed: bool) -> bool:
	var neighbor := wrapi(index, 0, GARDEN_COUNT) + 1
	if not removed and (_boundary_occupied(index, 1) or _boundary_occupied(neighbor, -1)):
		estate.last_error = "Clear landscaping and placed items beside this hedge before restoring it."
		return false
	if not estate.set_boundary("Garden_%02d" % index, "Garden_%02d" % neighbor, removed): return false
	_apply_estate_boundaries()
	return true

func _boundary_occupied(index: int, side: int) -> bool:
	ensure_ground_editor(index)
	var normal := Vector2(cos(side * SECTOR_ANGLE / 2), -sin(side * SECTOR_ANGLE / 2))
	if ground_editor_sessions.has(index):
		var surface = ground_editor_sessions[index].store
		for key in surface.cells:
			if absf(normal.dot(surface.cell_center(surface._coord(key)))) < 1.11: return true
	var scope := "garden" if index == 1 else "garden_%02d" % index
	if market_garden != null:
		for record in market_garden.store.data.placed:
			if record.get("area", "garden") != scope: continue
			var item: Dictionary = preload("res://features/market/catalog.gd").by_id(record.id)
			if absf(normal.dot(Vector2(record.x, record.z))) < float(item.radius) + .95: return true
	return false

func ensure_ground_editor(index: int = 0) -> void:
	if index == 0: index = selected_estate_garden
	if not owns_estate_garden(index): return
	if not ground_editor_sessions.has(index):
		var session := preload("res://features/garden_editor/editor_session.gd").new()
		session.name = "GroundEditorSession%02d" % index
		add_child(session)
		# Retain the original Garden 01 identity, owner and seed byte-for-byte.
		var context := "local_demo_neighborhood_garden_%02d" % index
		session.configure(self, get_node("Garden_%02d" % index), context, "local-demo", "local-demo", 20261013,
			func() -> bool: return owns_estate_garden(index),
			func(side: int) -> bool: return is_estate_boundary_open(index, side))
		session.status_prefix = "Your estate · Garden %02d • " % index
		ground_editor_sessions[index] = session
	ground_editor_session = ground_editor_sessions[index]

func restore_estate_landscaping() -> void:
	for index in range(1, GARDEN_COUNT + 1):
		if owns_estate_garden(index): ensure_ground_editor(index)
	ensure_ground_editor(selected_estate_garden)

func save_estate_progress() -> bool:
	if not estate.readable or not estate.save(): return false
	for session in ground_editor_sessions.values():
		if not session.save_loaded_ok: return false
		if session.store.transaction: session.store.commit_stroke()
		if not session.store.save_to(): return false
	return true

func open_ground_editor() -> void:
	if not owns_estate_garden(selected_estate_garden):
		estate_panel.open()
		return
	ensure_ground_editor()
	ground_editor_session.open()

func explore_estate_garden(index: int) -> void:
	selected_estate_garden = index
	set_walking_mode(false)
	focus = get_node("Garden_%02d" % index).to_global(Vector3(0, .1, 70))
	distance = 95
	pitch = .95
	_update_camera()
