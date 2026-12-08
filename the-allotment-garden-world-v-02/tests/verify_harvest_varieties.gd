extends SceneTree
## Fictional isolated profile. The per-store clock is never exposed in gameplay.
const Profiles := preload("res://features/profiles/local_profiles.gd")
const Store := preload("res://features/market/market_store.gd")
const Growth := preload("res://features/market/plant_growth.gd")
const DAY := 86400
const VARIETIES := ["basil", "cosmos", "daisy", "lavender"]

class TestClock:
	var at := 1800000000
	func read() -> int: return at

func _initialize() -> void: call_deferred("verify")

func verify() -> void:
	assert(not Profiles.new().create("Variety fixture").is_empty())
	var clock := TestClock.new()
	var started: int = clock.at
	var world = load("res://main.tscn").instantiate()
	root.add_child(world)
	await process_frame
	var hud = world.get_node("GameHUD")
	var garden = world.market_garden
	for index in range(VARIETIES.size()):
		var species: String = VARIETIES[index]
		hud._open_market("inventory")
		var screen = hud.market_screen
		screen._show_placed()
		if index == 0: await _capture("variety-seeds.png")
		var seed_control := "ChooseBasilSeeds" if species == "basil" else "ChooseSeeds_" + species
		screen.details.get_node(seed_control).pressed.emit()
		assert(screen.selected == species + "@seed")
		screen.details.get_node("PlaceGarden").pressed.emit()
		assert(garden.active and garden.item_id == species + "@seed")
		garden.store = Store.new("", clock.read)
		assert(garden.place_at(Vector2(4 + index * 4, 55)))
		garden.finish()
		var store := Store.new("", clock.read)
		assert(store.data.placed[index].growth.started_at == started)
		assert(not store.harvest(index) and not store.sell_harvest(species))
		assert(store.water(index))
	var purse: int = Store.new("", clock.read).data.runes
	var identifiers: Array = []
	for record in Store.new("", clock.read).data.placed: identifiers.append(record.uid)
	for index in range(VARIETIES.size()):
		var species: String = VARIETIES[index]
		clock.at = started + int(Growth.PLANTS[species].days[4]) * DAY - 1
		var store := Store.new("", clock.read)
		assert(not store.harvest(index), species + " must reach its full-size boundary")
		clock.at += 1
		store = Store.new("", clock.read) # Offline elapsed time without save rewriting.
		assert(store.data.placed[index].growth.started_at == started)
		assert(Growth.state(species, Growth.age_days(store.data.placed[index], clock.at)).stage == 4)
		hud._open_market("inventory")
		var screen = hud.market_screen
		screen.store = store
		screen._show_placed()
		var crop: Dictionary = Store.Harvest.CROPS[species]
		_press(screen.details, "Harvest %d · %s" % [crop.quantity, Store.Catalog.by_id(species).name])
		assert(store.data.harvest_stock[species] == crop.quantity)
		assert(not store.harvest(index), "Immediate replay must not duplicate stock")
		for count in range(crop.quantity):
			_press(screen.details, "%s ×%d · Sell one" % [crop.name, crop.quantity - count])
			purse += int(crop.runes)
			assert(store.data.runes == purse)
		assert(store.data.harvest_stock[species] == 0 and not store.sell_harvest(species))
		var interval: int = Store.Harvest.interval_seconds(species)
		clock.at += interval - 1
		assert(not store.harvest(index), "Species-specific cooldown is strict")
		clock.at += 1
		assert(store.harvest(index), "Harvest opens exactly at its own real-time cooldown")
		var after: Dictionary = store.data.duplicate(true)
		clock.at -= interval
		assert(not store.harvest(index) and store.data == after, "Rollback cannot harvest again")
		clock.at += interval
		if species == "lavender":
			screen._show_placed()
			await process_frame
			screen.details.get_parent().scroll_vertical = 10000
			await _capture("lavender-sale.png")
	hud._close()
	assert(world.local_vault.save())
	world.free()
	world = load("res://main.tscn").instantiate()
	root.add_child(world)
	await process_frame
	var reopened := Store.new("", clock.read)
	assert(reopened.data.runes == purse and reopened.data.placed.size() == 4)
	assert(reopened.data.observations.size() == 12)
	for index in range(VARIETIES.size()):
		var species: String = VARIETIES[index]
		assert(reopened.data.placed[index].uid == identifiers[index])
		assert(reopened.data.placed[index].growth.started_at == started)
		assert(reopened.data.harvest_stock[species] == Store.Harvest.CROPS[species].quantity)
	var before: Dictionary = reopened.data.duplicate(true)
	assert(not reopened.sell_harvest("untrusted_client_plant") and reopened.data == before)
	# Existing version-1 profile bytes remain readable and no unknown crop is adopted.
	assert(reopened.data.version == 1)
	hud = world.get_node("GameHUD")
	hud.get_child(0).get_child(0).get_node("Journal").pressed.emit()
	var entries = hud.content.get_child(0).get_child(0)
	assert(entries.get_child_count() == 12)
	assert(entries.get_child(0).text.contains("Harvested " + Store.Catalog.by_id("lavender").name))
	for species in VARIETIES:
		var harvest_count := 0
		for entry in entries.get_children():
			if entry.text.contains("Harvested " + Store.Catalog.by_id(species).name): harvest_count += 1
		assert(harvest_count == 2)
	await _capture("varieties-diary.png")
	world.free()
	print("PASS four harvest varieties: playable seed routes, real-day maturity, species cooldowns, replay/rollback rejection, exact stock/sale conservation, stable IDs, vault and twelve Diary observations")
	quit()

func _press(container: Control, prefix: String) -> void:
	for child in container.get_children():
		if child is Button and child.text.begins_with(prefix):
			child.pressed.emit()
			return
	assert(false, "Missing playable control: " + prefix)

func _capture(filename: String) -> void:
	var args := OS.get_cmdline_user_args()
	var at := args.find("--screenshot-dir")
	if at < 0 or at + 1 >= args.size(): return
	assert(DisplayServer.get_name() != "headless")
	var directory: String = args[at + 1]
	assert(DirAccess.make_dir_recursive_absolute(directory) == OK)
	for frame in range(3): await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(directory.path_join(filename)) == OK)
