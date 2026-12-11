extends SceneTree
## Focused command-layer checks; use an isolated writable XDG_DATA_HOME.
const Store := preload("res://features/garden_editor/ground_cover/surface_store.gd")
const Adapter := preload("res://features/garden_editor/ground_cover/terrain_adapter.gd")

func _initialize() -> void:
	call_deferred("_verify")

func _verify() -> void:
	var grants := {"Garden_01": true, "Garden_02": false}
	var stores: Array = []
	for index in range(1, 3):
		var parcel := "Garden_%02d" % index
		var store := Store.new()
		root.add_child(store)
		store.configure("local_demo_neighborhood_garden_%02d" % index, "local-demo", "local-demo", 20261013, Rect2(-10, -10, 20, 20), func(point: Vector2) -> bool: return point.length() < 9, func(_point: Vector2) -> float: return 0.1)
		store.edit_authorized = func() -> bool: return grants[parcel]
		stores.append(store)
	var shape := {"type": "brush", "points": [Vector2(2, 2)], "width": 2.0}
	var style: Dictionary = stores[0].catalog.default_style("brick")
	assert(stores[0].apply_shape(shape, style) > 0)
	assert(stores[1].apply_shape(shape, style) == 0)
	grants.Garden_02 = true
	assert(stores[1].apply_shape(shape, style) > 0)
	assert(stores[0].context_id != stores[1].context_id)
	var path := "user://estate_landscaping_test.json"
	assert(stores[0].save_to(path))
	var original := FileAccess.get_file_as_string(path)
	var saved: Dictionary = stores[0].snapshot()
	assert(saved.context_id == "local_demo_neighborhood_garden_01")
	assert(saved.owner_id == "local-demo" and saved.world_seed == 20261013)
	# Permission is checked by commands, including direct calls and mid-stroke.
	assert(stores[0].begin_stroke())
	stores[0].apply_shape({"type": "brush", "points": [Vector2(-2, -2)], "width": 2.0}, style)
	grants.Garden_01 = false
	assert(not stores[0].commit_stroke())
	assert(stores[0].snapshot() == saved)
	assert(not stores[0].undo() and not stores[0].redo())
	assert(not stores[0].save_to(path) and not stores[0].load_from(path))
	assert(not stores[0].restore_snapshot(saved))
	assert(FileAccess.get_file_as_string(path) == original)
	grants.Garden_01 = true
	assert(stores[0].load_from(path))
	assert(stores[0].snapshot() == saved)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	# Removing a shared hedge lifts only its clearance margin, never mesh limits.
	var adapter := Adapter.new()
	adapter.bounds = Rect2(-10, -10, 20, 20)
	adapter.outline = PackedVector2Array([Vector2(-10, -10), Vector2(10, -10), Vector2(10, 10), Vector2(-10, 10)])
	adapter.flat_height = 0.1
	adapter.shared_boundaries = [PackedVector2Array([Vector2(-10, -10), Vector2(-10, 10)]), PackedVector2Array([Vector2(10, -10), Vector2(10, 10)])]
	assert(not adapter.contains(Vector2(-9.5, 0)))
	adapter.boundary_open = func(side: int) -> bool: return side == -1
	assert(adapter.contains(Vector2(-9.5, 0)))
	assert(not adapter.contains(Vector2(9.5, 0)))
	assert(not adapter.contains(Vector2(-10.5, 0)))
	for store in stores: store.free()
	await process_frame
	print("PASS: per-parcel landscaping grants, acquisition, revocation rollback, unchanged legacy scope/save roundtrip and one-sided hedge opening")
	quit()
