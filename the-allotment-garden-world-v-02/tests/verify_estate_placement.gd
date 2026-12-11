extends SceneTree
## Run with a fresh isolated XDG_DATA_HOME. Exercises the actual estate scene.
const Profiles := preload("res://features/profiles/local_profiles.gd")
const Store := preload("res://features/market/market_store.gd")
const Growth := preload("res://features/market/plant_growth.gd")

func _initialize() -> void:
	call_deferred("_verify")

func _verify() -> void:
	assert(Profiles.new().read().profiles.is_empty(), "Use a fresh test data directory")
	assert(not Profiles.new().create("Estate placement test").is_empty())
	var world = load("res://estate.tscn").instantiate()
	root.add_child(world)
	await process_frame
	var placement = world.market_garden
	assert(not placement.begin("bench", "courtyard"), "Explore before choosing; no edits")
	assert(not placement.begin("rose", "garden"))
	assert(world.estate.select_starting("Garden_02"), world.estate.last_error)
	assert(not placement.begin("rose", "garden"), "Garden 01 is not automatically owned")
	assert(placement.begin("basil@seed", "garden_02"))
	assert(not placement.place_at(Vector2(100, 55)), "The full footprint must remain in authorized ground")
	assert(placement.place_at(Vector2(4, 55)))
	placement.finish()
	assert(world.estate.grant_test_runes())
	assert(world.estate.acquire("Garden_03"))
	assert(placement.begin("cosmos", "garden_03"))
	assert(placement.place_at(Vector2(4, 55)))
	placement.finish()
	assert(placement.begin("doric_column", "garden_02"))
	assert(placement.place_at(Vector2(10, 70)))
	placement.finish()
	assert(not placement.begin("bench", "garden_04"))
	assert(placement.begin("bench", "courtyard"))
	assert(placement.place_at(Vector2(4.5, 12)))
	placement.finish()

	var store := Store.new()
	assert(store.data.placed.size() == 4)
	var history: Dictionary = store.data.duplicate(true)
	history.placed[0].growth.started_at -= 60 * 86400
	history.placed[1].growth.started_at -= 15 * 86400
	assert(store._commit(history))
	placement.reload_items()
	assert(placement.roots.garden_02.get_child_count() == 2)
	assert(placement.roots.garden_03.get_child_count() == 1)
	assert(placement.store.water(0))
	assert(placement.store.harvest(0))
	assert(placement.store.harvest(1))
	assert(not placement.store.harvest(0), "No duplicate harvest")
	var age := Growth.age_days(placement.store.data.placed[0], Time.get_unix_time_from_system())
	assert(age == float(Growth.PLANTS.basil.days[4]), "Offline elapsed time reaches the existing mature-age cap across owned wedges")
	assert(world.local_vault.save())
	world.free()
	world = load("res://estate.tscn").instantiate()
	root.add_child(world)
	await process_frame
	placement = world.market_garden
	assert(placement.roots.garden_02.get_child_count() == 2 and placement.roots.garden_03.get_child_count() == 1)
	assert(not placement.store.harvest(0), "Cooldown persisted")
	assert(placement.store.retrieve(0), "Retrieval works outside Garden 01")
	assert(placement.store.count("basil") == 1)
	# A policy change must be checked again at mutation time, including direct calls.
	var guarded: Dictionary = placement.store.data.duplicate(true)
	placement.store.authorize_area = func(_scope: String) -> bool: return false
	assert(not placement.store.place("rose", Vector2(4, 55), 0, "garden_03"))
	assert(not placement.store.water(0))
	assert(not placement.store.harvest(0))
	assert(not placement.store.retrieve(0))
	assert(guarded == placement.store.data)
	placement.reload_items()
	var hud = world.get_node("GameHUD")
	hud._open_market("shop")
	var screen = hud.market_screen
	var choice: OptionButton = screen.details.get_node("OwnedGardenChoice")
	assert(choice.item_count == 2)
	assert(choice.get_item_text(0) == "Garden 02" and choice.get_item_text(1) == "Garden 03")
	assert(not screen.details.get_node("PlaceGarden").disabled)
	hud._close()
	world.free()
	print("PASS: estate planting/building/courtyard, unowned/full-footprint guards, offline growth, care/harvest/cooldown/retrieval, multi-wedge save/reopen and owned destination UI")
	quit()
