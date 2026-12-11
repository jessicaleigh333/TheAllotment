extends SceneTree
## Creates progress through the retained neighborhood scene, then loads the estate.
const Profiles := preload("res://features/profiles/local_profiles.gd")
const Appearance := preload("res://features/avatar/appearance.gd")
const Growth := preload("res://features/market/plant_growth.gd")
const Estate := preload("res://features/estate/estate_store.gd")

func _initialize() -> void: call_deferred("verify")

func verify() -> void:
	assert(Profiles.new().read().profiles.is_empty(), "Use a fresh isolated XDG_DATA_HOME")
	assert(not Profiles.new().create("Legacy migration fixture").is_empty())
	var world = load("res://main.tscn").instantiate()
	root.add_child(world)
	await process_frame
	var placement = world.market_garden
	assert(placement.begin("basil@seedling", "garden"))
	assert(placement.place_at(Vector2(4, 55)))
	placement.finish()
	assert(placement.begin("roman_plinth", "garden"))
	assert(placement.place_at(Vector2(4, 65)))
	placement.finish()
	var aged: Dictionary = placement.store.data.duplicate(true)
	aged.placed[0].growth.started_at -= 4 * 86400
	assert(placement.store._commit(aged))
	placement.reload_items()
	assert(placement.store.water(0))
	world.ensure_ground_editor()
	var ground = world.ground_editor_session.store
	assert(ground.begin_stroke())
	assert(ground.apply_shape({"type": "brush", "points": [Vector2(4, 75)], "width": 2.0}, ground.catalog.default_style("brick")) > 0)
	ground.commit_stroke()
	var favorites = preload("res://features/garden_editor/ground_cover/favorites.gd").new(ground.catalog)
	assert(favorites.save_color(Color("e2bf88")))
	assert(favorites.save_combination(ground.catalog.default_style("brick")))
	var appearance := Appearance.defaults()
	appearance.hair_style = "braids"
	assert(Appearance.save(appearance))
	world.player.position = Vector3(2, .12, 18)
	assert(world.local_vault.save(), world.local_vault.last_error)
	assert(world.local_vault.save(), "A previous rotating ZIP must exist in the fixture")
	var saved_ground: Dictionary = ground.snapshot()
	var saved_market: Dictionary = {}
	var sample_time := int(Time.get_unix_time_from_system())
	var saved_age := 0.0
	var saved_weather: Dictionary = world.get_node("GardenWeather").daily_weather(20798)
	var save_root := Profiles.save_root()
	var files := ["market.json", "session.json", "avatar/appearance.json", "vault/latest.zip", "vault/previous.zip", "ground_cover/favorites.json", "ground_cover/" + Estate.LEGACY_CONTEXT + ".json"]
	# The retained scene performs its normal growth checkpoint on exit. Migration begins after that checkpoint.
	world.free()
	saved_market = JSON.parse_string(FileAccess.get_file_as_string(save_root + "market.json"))
	saved_age = Growth.age_days(saved_market.placed[0], sample_time)
	var original_bytes := {}
	for name in files:
		assert(FileAccess.file_exists(save_root + name))
		original_bytes[name] = FileAccess.get_file_as_bytes(save_root + name)
	assert(not FileAccess.file_exists(save_root + "estate.json"), "Retained neighborhood does not implicitly migrate ownership")

	world = load("res://estate.tscn").instantiate()
	root.add_child(world)
	await process_frame
	assert(world.estate.readable, world.estate.last_error)
	assert(world.estate.owned_parcels() == ["Garden_01"], "Existing editing scope is retained as the free local wedge")
	assert(world.estate.data.selected_starting_id == "Garden_01")
	assert(world.estate.data.world_seed == Estate.WORLD_SEED)
	assert(world.ground_editor_session != null, "Legacy landscaping restores without opening an editor")
	assert(Estate._same(world.ground_editor_session.store.snapshot(), saved_ground), "Cell records, material styles, context and seed are preserved")
	assert(world.ground_editor_session.store.context_id == Estate.LEGACY_CONTEXT)
	assert(world.market_garden.roots.garden.get_child_count() == 2, "Original plant and construction remain rendered")
	var migrated_market: Dictionary = world.market_garden.store.data
	assert(Estate._same(migrated_market, saved_market), "Inventory, Runes, object IDs, scope, support records and biological timestamps stay unchanged")
	assert(is_equal_approx(Growth.age_days(migrated_market.placed[0], sample_time), saved_age), "Migration does not restart or advance plant age")
	assert(migrated_market.placed[0].growth.started_at == saved_market.placed[0].growth.started_at)
	assert(migrated_market.placed[0].uid == saved_market.placed[0].uid)
	assert(migrated_market.placed[0].last_watered_at == saved_market.placed[0].last_watered_at)
	assert(Appearance.load_saved().hair_style == "braids")
	assert(is_equal_approx(world.player.position.x, 2), "Session position survives migration")
	assert(world.get_node("GardenWeather").daily_weather(20798) == saved_weather, "Weather generation retains the original seed")
	for name in files:
		assert(FileAccess.get_file_as_bytes(save_root + name) == original_bytes[name], "Migration must leave original bytes unchanged: " + name)
		assert(FileAccess.get_file_as_bytes(save_root + "estate-migration-original/" + name) == original_bytes[name], "Verified migration recovery copy missing: " + name)
	var estate_id: String = world.estate.data.estate_id
	world.free()
	world = load("res://estate.tscn").instantiate()
	root.add_child(world)
	await process_frame
	assert(world.estate.data.estate_id == estate_id and world.estate.owned_parcels() == ["Garden_01"], "Repeated loading cannot migrate twice or duplicate land")
	assert(world.market_garden.store.data.placed.size() == 2, "Repeated loading cannot duplicate placed objects")
	assert(world.local_vault.save(), world.local_vault.last_error)
	var zip := ZIPReader.new()
	assert(zip.open(save_root + "vault/latest.zip") == OK)
	assert(zip.file_exists("estate.json"), "Ongoing vault checkpoints include the new ownership sidecar")
	zip.close()
	for name in files:
		assert(FileAccess.get_file_as_bytes(save_root + "estate-migration-original/" + name) == original_bytes[name], "New checkpoint must retain pre-migration recovery bytes")
	world.free()
	print("PASS: real neighborhood→estate fixture preserves original/recovery bytes, plant age/timestamps/IDs, building, surfaces, inventory, appearance, position, weather and idempotent reopen; new ownership enters vault backups")
	quit()
