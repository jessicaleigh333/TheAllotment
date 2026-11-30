extends SceneTree
## Fictional isolated profile; advances only an injected per-store test clock.
const Profiles := preload("res://features/profiles/local_profiles.gd")
const Store := preload("res://features/market/market_store.gd")
const Growth := preload("res://features/market/plant_growth.gd")
const DAY := 86400

class TestClock:
	var at := 1800000000
	func read() -> int:
		return at

func _initialize() -> void:
	call_deferred("_verify")

func _verify() -> void:
	assert(not Profiles.new().create("Seed journey fixture").is_empty())
	var clock := TestClock.new()
	var world = load("res://main.tscn").instantiate()
	root.add_child(world)
	await process_frame
	var hud = world.get_node("GameHUD")
	hud._open_market("inventory")
	var screen = hud.market_screen
	screen._show_placed()
	assert(_text_contains(screen.details, "offline profile"))
	screen.details.get_node("ChooseBasilSeeds").pressed.emit()
	assert(screen.mode == "market" and screen.category == "Seeds")
	assert(screen.selected == "basil@seed" and screen.shop_stage == 0)
	assert(screen.details.get_node("PlaceGarden").disabled == false)
	# Use the actual placement control and Garden 01 terrain/collision path.
	screen.details.get_node("PlaceGarden").pressed.emit()
	var garden = world.market_garden
	assert(garden.active and garden.item_id == "basil@seed")
	garden.store = Store.new("", clock.read)
	assert(garden.place_at(Vector2(4, 55)))
	garden.finish()
	var store = Store.new("", clock.read)
	var started: int = int(store.data.placed[0].growth.started_at)
	var purse: int = int(store.data.runes)
	assert(started == clock.at and Growth.age_days(store.data.placed[0], clock.at) == 0)
	assert(not store.harvest(0), "A new seed cannot yield")
	assert(not store.sell_harvest("basil"), "Missing stock cannot create Runes")
	assert(store.water(0))
	assert(store.data.runes == purse and store.data.placed[0].growth.started_at == started)
	clock.at = started + 56 * DAY - 1
	assert(not store.harvest(0), "Full-size boundary is strict")
	# Reopen after offline elapsed time; no saved timestamp is rewritten by the test.
	clock.at += 1
	store = Store.new("", clock.read)
	assert(Growth.state("basil", Growth.age_days(store.data.placed[0], clock.at)).stage == 4)
	hud._open_market("inventory")
	screen = hud.market_screen
	screen.store = store
	screen._show_placed()
	await _capture("growing-steps.png")
	await _capture("ready-to-harvest.png", screen.details.get_parent())
	_press(screen.details, "Harvest 3 · Sweet basil")
	assert(store.data.harvest_stock.basil == 3 and store.data.runes == purse)
	assert(not store.harvest(0), "Repeated harvest does not duplicate stock")
	_press(screen.details, "Basil sprig ×3 · Sell one")
	assert(store.data.harvest_stock.basil == 2 and store.data.runes == purse + 2)
	await _capture("harvest-sale.png", screen.details.get_parent())
	assert(store.data.placed.size() == 1 and store.data.placed[0].growth.started_at == started)
	var sold: Dictionary = store.data.duplicate(true)
	assert(not store.sell_harvest("unknown") and store.data == sold)
	clock.at -= 1
	assert(not store.harvest(0), "Clock rollback cannot bypass harvest cooldown")
	clock.at += 1
	hud._close()
	assert(world.local_vault.save())
	world.free()
	world = load("res://main.tscn").instantiate()
	root.add_child(world)
	await process_frame
	store = Store.new("", clock.read)
	assert(store.data.harvest_stock.basil == 2 and store.data.runes == purse + 2)
	assert(store.data.placed[0].growth.started_at == started and not store.harvest(0))
	assert(store.data.observations.size() == 2)
	hud = world.get_node("GameHUD")
	hud.get_child(0).get_child(0).get_node("Journal").pressed.emit()
	var entries = hud.content.get_child(0).get_child(0)
	assert(entries.get_child_count() == 2)
	assert(entries.get_child(0).text.contains("Harvested Sweet basil"))
	assert(entries.get_child(1).text.contains("Watered Sweet basil"))
	await _capture("garden-diary.png")
	world.free()
	print("PASS: seed selection/terrain placement, exact real-day maturity, offline reopen, watering/harvest Diary, stock/sale conservation, replay/rollback rejection and vault retention")
	quit()

func _press(container: Control, prefix: String) -> void:
	for child in container.get_children():
		if child is Button and child.text.begins_with(prefix):
			child.pressed.emit()
			return
	assert(false, "Missing playable control: " + prefix)

func _text_contains(container: Control, fragment: String) -> bool:
	for child in container.get_children():
		if child is Label and child.text.contains(fragment):
			return true
	return false

func _capture(filename: String, scroll: ScrollContainer = null) -> void:
	var args := OS.get_cmdline_user_args()
	var index := args.find("--screenshot-dir")
	if index < 0 or index + 1 >= args.size(): return
	assert(DisplayServer.get_name() != "headless", "Screenshots require a rendering display")
	var directory: String = args[index + 1]
	assert(DirAccess.make_dir_recursive_absolute(directory) == OK)
	for frame in range(3):
		await process_frame
	if scroll != null:
		scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)
		await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(directory.path_join(filename)) == OK)
