extends SceneTree
## Run with fresh isolated XDG_DATA_HOME; exercises the actual estate scene.
const Profiles := preload("res://features/profiles/local_profiles.gd")
const Growth := preload("res://features/market/plant_growth.gd")
const Store := preload("res://features/market/market_store.gd")

func _initialize() -> void:
	call_deferred("_verify")

func _frames(count: int) -> void:
	for index in range(count): await physics_frame

func _files(folder: String, prefix: String = "") -> Array[String]:
	var result: Array[String] = []
	for name in DirAccess.get_files_at(folder + prefix): result.append(prefix + name)
	for name in DirAccess.get_directories_at(folder + prefix):
		result.append_array(_files(folder, prefix + name + "/"))
	result.sort()
	return result

func _write_bytes(path: String, bytes: PackedByteArray) -> void:
	assert(DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir())) == OK)
	var file := FileAccess.open(path, FileAccess.WRITE)
	assert(file != null)
	file.store_buffer(bytes)
	file.flush()
	assert(file.get_error() == OK)
	file.close()
	assert(FileAccess.get_file_as_bytes(path) == bytes)

func _layout(world: Node3D) -> Dictionary:
	var result := {}
	for index in range(1, 10):
		var garden: Node3D = world.get_node("Garden_%02d" % index)
		var lawn: MeshInstance3D = garden.get_node("WedgeGround")
		var vertices: PackedVector3Array = lawn.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var area := 0.0
		for vertex in range(0, vertices.size(), 3):
			var a := lawn.to_global(vertices[vertex])
			var b := lawn.to_global(vertices[vertex + 1])
			var c := lawn.to_global(vertices[vertex + 2])
			area += (b - a).cross(c - a).length() * 0.5
		assert(absf(area - 1.84 * 4046.8564224) < 0.2)
		result[str(garden.name)] = {"vertices": vertices, "transform": garden.transform}
	result.courtyard = world.get_node("CircularCourtyard/StonePaving").mesh.get_faces()
	return result

func _verify() -> void:
	var profiles := Profiles.new()
	assert(profiles.read().profiles.is_empty(), "Use fresh isolated test data")
	assert(not profiles.create("Estate integration").is_empty())
	var world = load("res://estate.tscn").instantiate()
	root.add_child(world)
	await process_frame
	assert(world.estate.readable and world.estate.owned_parcels().is_empty())
	assert(not world.can_edit_estate_area("garden_05"))
	assert(not world.market_garden.begin("basil", "garden_05"))
	var original_layout := _layout(world)
	var weather = world.get_node("GardenWeather")
	weather.set_simulation_time(1797026400)
	var original_weather: Dictionary = weather.current_weather()
	# Exploration never grants land. Any wedge can be the one free choice.
	world.explore_estate_garden(5)
	assert(world.estate.owned_parcels().is_empty())
	assert(world.estate.select_starting("Garden_05"))
	assert(world.owns_estate_garden(5) and not world.owns_estate_garden(1))
	assert(not world.estate.select_starting("Garden_01"))
	assert(not world.estate.acquire("Garden_06"))
	assert(world.estate.grant_test_runes(500))
	assert(world.estate.acquire("Garden_06"))
	assert(int(world.estate.data.local_test_runes) == 400)
	assert(world.estate.owned_parcels() == ["Garden_05", "Garden_06"])
	assert(not world.set_estate_boundary(6, true), "An unowned neighbor must protect its shared hedge")
	world.estate_panel.close()
	var placement = world.market_garden
	assert(not placement.begin("basil", "garden_07"))
	assert(not placement.store.place("basil", Vector2(4, 55), 0, "garden_07"))
	world.ensure_ground_editor(7)
	assert(not world.ground_editor_sessions.has(7))
	# Planting and construction use the existing commands in each owned wedge.
	for pair in [["garden_05", "basil"], ["garden_06", "cosmos"]]:
		assert(placement.begin(pair[1], pair[0]))
		assert(placement.place_at(Vector2(4, 55)))
		placement.finish()
		assert(placement.begin("roman_plinth", pair[0]))
		assert(placement.place_at(Vector2(4, 65)))
		placement.finish()
	var history: Dictionary = placement.store.data.duplicate(true)
	var times := {}
	for record in history.placed:
		if record.has("growth"):
			record.growth.started_at -= 60 * 86400
			times[record.uid] = record.growth.started_at
	assert(placement.store._commit(history))
	placement.reload_items()
	assert(placement.store.harvest(0))
	assert(placement.store.harvest(2))
	assert(not placement.store.harvest(0), "Harvest must respect its real-time cooldown")
	assert(int(placement.store.data.harvest_stock.basil) == 3)
	assert(int(placement.store.data.harvest_stock.cosmos) == 2)
	var surfaces := {}
	for index in [5, 6]:
		world.ensure_ground_editor(index)
		var session = world.ground_editor_session
		assert(session.store.can_edit())
		assert(session.store.apply_shape({"type": "brush", "points": [Vector2(4, 75)], "width": 2.0}, session.store.catalog.default_style("brick")) > 0)
		surfaces[index] = session.store.snapshot()
	# A closed original hedge blocks the actual avatar; opening removes collision.
	world.set_walking_mode(true)
	world.orbit = 0.0
	var player = world.player
	player.use_requested_direction = true
	player.position = Vector3(2.0, 0.2, -94.0)
	player.velocity = Vector3.ZERO
	player.requested_direction = Vector2(-1, 0)
	await _frames(120)
	assert(player.position.x > 0.0, "Closed shared hedge did not block walking")
	player.requested_direction = Vector2.ZERO
	assert(world.set_estate_boundary(5, true))
	await _frames(2)
	var divider = world.get_node("Garden_05/SharedHedge")
	assert(not divider.visible)
	var shapes: Array = divider.find_children("*", "CollisionShape3D", true, false)
	assert(not shapes.is_empty())
	for shape in shapes: assert(shape.disabled)
	player.position = Vector3(2.0, 0.2, -94.0)
	player.velocity = Vector3.ZERO
	player.requested_direction = Vector2(-1, 0)
	await _frames(150)
	assert(player.position.x < -2.0, "Opened shared hedge blocked walking: " + str(player.position))
	player.requested_direction = Vector2.ZERO
	assert(world.is_estate_boundary_open(5, 1) and world.is_estate_boundary_open(6, -1))
	var edge_store = world.ground_editor_sessions[5].store
	var angle: float = world.SECTOR_ANGLE / 2.0 - 0.004
	var edge_point := Vector2(sin(angle), cos(angle)) * 94.0
	var edge_brush := {"type": "brush", "points": [edge_point], "width": 1.5}
	assert(edge_store.apply_shape(edge_brush, edge_store.catalog.default_style("brick")) > 0)
	assert(not world.set_estate_boundary(5, false), "A restored hedge must not invalidate landscaping beside an opened seam")
	assert(world.is_estate_boundary_open(5, 1))
	assert(edge_store.apply_shape(edge_brush, {}, "erase") > 0)
	assert(edge_store.snapshot() == surfaces[5])
	assert(world.set_estate_boundary(5, false))
	await _frames(2)
	assert(divider.visible)
	for shape in shapes: assert(not shape.disabled)
	assert(world.set_estate_boundary(5, true))
	await _frames(2)
	assert(world.local_vault.save(), world.local_vault.last_error)
	var zip := ZIPReader.new()
	assert(zip.open(Profiles.save_root() + "vault/latest.zip") == OK)
	for name in ["estate.json", "market.json", "session.json", "ground_cover/local_demo_neighborhood_garden_05.json", "ground_cover/local_demo_neighborhood_garden_06.json"]:
		assert(zip.file_exists(name), "Vault omitted " + name)
	var checkpoint_files := {}
	for name in zip.get_files(): checkpoint_files[name] = zip.read_file(name)
	zip.close()
	var checkpoint_archive := FileAccess.get_file_as_bytes(Profiles.save_root() + "vault/latest.zip")
	_write_bytes("user://estate_manual_recovery/checkpoint.zip", checkpoint_archive)
	var estate_id: String = world.estate.data.estate_id
	world.free()
	world = load("res://estate.tscn").instantiate()
	root.add_child(world)
	await process_frame
	assert(world.estate.data.estate_id == estate_id)
	assert(world.estate.owned_parcels() == ["Garden_05", "Garden_06"])
	assert(world.estate.boundary_removed("Garden_05", "Garden_06"))
	assert(not world.get_node("Garden_05/SharedHedge").visible)
	for index in [5, 6]:
		assert(world.ground_editor_sessions.has(index))
		assert(world.ground_editor_sessions[index].store.snapshot() == surfaces[index])
	for scope in ["garden_05", "garden_06"]: assert(world.market_garden.roots[scope].get_child_count() == 2)
	for record in world.market_garden.store.data.placed:
		if not record.has("growth"): continue
		assert(record.growth.started_at == times[record.uid])
		assert(Growth.state(Growth.species(record.id), Growth.age_days(record, Time.get_unix_time_from_system())).stage == 4)
	assert(not world.market_garden.store.harvest(0), "Harvest cooldown did not survive reload")
	assert(_layout(world) == original_layout)
	world.get_node("GardenWeather").set_simulation_time(1797026400)
	assert(world.get_node("GardenWeather").current_weather() == original_weather)
	# Model a later checkpoint before manually restoring the complete earlier vault.
	assert(world.estate.acquire("Garden_07"))
	world.ensure_ground_editor(7)
	var newer_ground = world.ground_editor_session.store
	assert(newer_ground.apply_shape({"type": "brush", "points": [Vector2(4, 75)], "width": 2.0}, newer_ground.catalog.default_style("moss")) > 0)
	var changed_ground = world.ground_editor_sessions[5].store
	assert(changed_ground.apply_shape({"type": "brush", "points": [Vector2(-4, 80)], "width": 2.0}, changed_ground.catalog.default_style("moss")) > 0)
	assert(world.market_garden.begin("roman_plinth", "garden_07"))
	assert(world.market_garden.place_at(Vector2(4, 65)))
	world.market_garden.finish()
	assert(world.local_vault.save(), world.local_vault.last_error)
	assert(world.owns_estate_garden(7))
	world.free()
	var save_root := Profiles.save_root()
	var recovery_root := "user://estate_manual_recovery/newer-profile/"
	var newer_files := _files(save_root)
	assert(newer_files.has("ground_cover/local_demo_neighborhood_garden_07.json"))
	# Preserve every newer file, including both vault generations, before restoring.
	for name in newer_files:
		_write_bytes(recovery_root + name, FileAccess.get_file_as_bytes(save_root + name))
	for name in newer_files:
		assert(FileAccess.get_file_as_bytes(recovery_root + name) == FileAccess.get_file_as_bytes(save_root + name))
		assert(DirAccess.remove_absolute(ProjectSettings.globalize_path(save_root + name)) == OK)
	assert(_files(save_root).is_empty())
	assert(zip.open("user://estate_manual_recovery/checkpoint.zip") == OK)
	for name in zip.get_files():
		assert(not name.begins_with("/") and not name.contains(":") and not name.contains("\\") and ".." not in name.split("/"))
		_write_bytes(save_root + name, zip.read_file(name))
	zip.close()
	assert(_files(save_root).size() == checkpoint_files.size())
	for name in checkpoint_files:
		assert(FileAccess.get_file_as_bytes(save_root + name) == checkpoint_files[name])
	world = load("res://estate.tscn").instantiate()
	root.add_child(world)
	await process_frame
	assert(world.estate.data.estate_id == estate_id)
	assert(world.estate.owned_parcels() == ["Garden_05", "Garden_06"])
	assert(not world.owns_estate_garden(7))
	assert(not world.ground_editor_sessions.has(7))
	assert(not FileAccess.file_exists(save_root + "ground_cover/local_demo_neighborhood_garden_07.json"))
	assert(world.estate.boundary_removed("Garden_05", "Garden_06"))
	for index in [5, 6]: assert(world.ground_editor_sessions[index].store.snapshot() == surfaces[index])
	var restored_market: Dictionary = JSON.parse_string(checkpoint_files["market.json"].get_string_from_utf8())
	assert(world.market_garden.store.data == restored_market)
	for scope in ["garden_05", "garden_06"]: assert(world.market_garden.roots[scope].get_child_count() == 2)
	assert(world.market_garden.roots.garden_07.get_child_count() == 0)
	for record in world.market_garden.store.data.placed:
		if record.has("growth"): assert(record.growth.started_at == times[record.uid])
	assert(_files(recovery_root) == newer_files)
	assert(FileAccess.get_file_as_bytes("user://estate_manual_recovery/checkpoint.zip") == checkpoint_archive)
	world.free()
	# The retained neighborhood is still playable with exactly the same geometry.
	world = load("res://main.tscn").instantiate()
	root.add_child(world)
	await process_frame
	assert(_layout(world) == original_layout)
	world.free()
	print("PASS estate integration: free wedge 05, local-test purchase 06, ownership guards, planting/building/harvest, per-wedge landscaping, physical shared-hedge passage, full vault rollback with newer files preserved, real elapsed growth, unchanged nine-wedge geometry and deterministic weather")
	quit()
