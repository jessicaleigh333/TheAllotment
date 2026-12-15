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

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.has("--restart-write") or args.has("--restart-sell") or args.has("--restart-resow"):
		call_deferred("verify_restart",args)
	else: call_deferred("verify")

func verify() -> void:
	assert(not Profiles.new().create("Variety fixture").is_empty())
	var clock := TestClock.new()
	var setup := Store.new("",clock.read)
	var initial := setup.data.duplicate(true)
	initial.runes = Store.Catalog.SEED_PRICE*VARIETIES.size()
	assert(setup._commit(initial)) # Exactly enough for initial packets, then earnings only.
	var started: int = clock.at
	var world = load("res://main.tscn").instantiate()
	root.add_child(world)
	await process_frame
	var hud = world.get_node("GameHUD")
	var garden = world.market_garden
	if OS.get_cmdline_user_args().has("--screenshot-dir"):
		var layer := CanvasLayer.new()
		layer.layer = 100
		root.add_child(layer)
		var badge := Label.new()
		badge.text = "Development verification · isolated profile · injected test dates"
		badge.position = Vector2(20,0)
		badge.add_theme_font_size_override("font_size",12)
		badge.add_theme_color_override("font_shadow_color",Color.BLACK)
		badge.add_theme_constant_override("shadow_offset_x",1)
		badge.add_theme_constant_override("shadow_offset_y",1)
		layer.add_child(badge)
	for index in range(VARIETIES.size()):
		var species: String = VARIETIES[index]
		hud._open_market("inventory")
		var screen = hud.market_screen
		screen._show_placed()
		if index == 0: await _capture("variety-seeds.png")
		var seed_control := "ChooseBasilSeeds" if species == "basil" else "ChooseSeeds_" + species
		screen.details.get_node(seed_control).pressed.emit()
		assert(screen.selected == species + "@seed")
		screen.store = Store.new("",clock.read)
		screen.refresh()
		assert(screen.details.get_node("PlaceGarden").disabled)
		var balance_before: int = screen.store.data.runes
		screen.details.get_node("Buy").pressed.emit()
		assert(screen.store.data.runes==balance_before-Store.Catalog.SEED_PRICE)
		assert(screen.store.count(species+"@seed")==1)
		assert(not screen.details.get_node("PlaceGarden").disabled)
		screen.details.get_node("PlaceGarden").pressed.emit()
		assert(garden.active and garden.item_id == species + "@seed")
		garden.store = Store.new("", clock.read)
		assert(garden.place_at(Vector2(4 + index * 4, 55)))
		assert(garden.store.count(species+"@seed")==0)
		var after_plant := FileAccess.get_file_as_bytes(garden.store.path)
		assert(not garden.place_at(Vector2(4+index*4,60)),"An empty packet cannot plant twice")
		assert(FileAccess.get_file_as_bytes(garden.store.path)==after_plant)
		garden.finish()
		var store := Store.new("", clock.read)
		assert(store.data.placed[index].growth.started_at == started)
		assert(not store.harvest(index) and not store.sell_harvest(species))
		assert(store.water(index))
	var purse: int = Store.new("", clock.read).data.runes
	assert(purse==0)
	var empty := Store.new("",clock.read)
	var unchanged := empty.data.duplicate(true)
	assert(not empty.buy("basil@seed") and empty.data==unchanged)
	assert(not empty.place("basil@seed",Vector2(0,0),0) and empty.data==unchanged)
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
		if species=="basil":
			await process_frame
			for control in screen.details.get_children():
				if control is Button and control.text.begins_with("Harvest 3"):
					screen.details.get_parent().ensure_control_visible(control)
			await _capture("ready-to-harvest.png")
		_press(screen.details, "Harvest %d · %s" % [crop.quantity, Store.Catalog.by_id(species).name])
		store = screen.store
		assert(store.data.harvest_stock[species] == crop.quantity)
		assert(not store.harvest(index), "Immediate replay must not duplicate stock")
		for count in range(crop.quantity):
			_press(screen.details, "%s ×%d · Sell one" % [crop.name, crop.quantity - count])
			store = screen.store
			purse += int(crop.runes)
			assert(store.data.runes == purse)
		assert(store.data.harvest_stock[species] == 0 and not store.sell_harvest(species))
		assert(screen.balance.text=="%d Runes" % purse)
		if species=="basil":
			screen.details.get_parent().scroll_vertical = 0
			await _capture("harvest-earnings.png")
		garden.refresh_growth(clock.at)
		assert(garden.roots.garden.get_child(index).current_stage==4)
		# Spend only earned Runes through the actual seed/Buy/plant controls.
		screen._choose_harvest_seeds(species)
		screen.details.get_node("Buy").pressed.emit()
		purse -= Store.Catalog.SEED_PRICE
		assert(screen.store.data.runes==purse and screen.store.count(species+"@seed")==1)
		if species=="basil":
			await process_frame
			screen.details.get_parent().ensure_control_visible(screen.details.get_node("PlaceGarden"))
			await _capture("earned-seeds.png")
		screen.details.get_node("PlaceGarden").pressed.emit()
		garden.store = Store.new("",clock.read)
		assert(garden.place_at(Vector2(4+index*4,60)))
		garden.finish()
		store = Store.new("",clock.read)
		assert(store.data.placed.size()==5+index and store.count(species+"@seed")==0)
		assert(store.data.placed[-1].growth.started_at==clock.at)
		assert(Growth.age_days(store.data.placed[-1],clock.at)==0)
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
			hud._open_market("inventory")
			screen = hud.market_screen
			screen.store = store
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
	assert(reopened.data.runes == purse and reopened.data.placed.size() == 8)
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
	verify_failed_save()
	print("PASS four paid seed-to-harvest loops: earnings-funded repurchase/planting, playable seed routes, real-day maturity, species cooldowns, replay/rollback rejection, exact stock/sale conservation, stable IDs, vault and twelve Diary observations")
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


func verify_restart(args: PackedStringArray) -> void:
	var clock := TestClock.new()
	if not args.has("--restart-write"): clock.at += 56*DAY
	var store := Store.new("user://seed-cycle-restart.json",clock.read)
	if args.has("--restart-write"):
		assert(not FileAccess.file_exists(store.path))
		var initial := store.data.duplicate(true)
		initial.runes = 5
		assert(store._commit(initial) and store.buy("basil@seed"))
		assert(store.place("basil@seed",Vector2(4,55),0))
		assert(store.data.runes==0 and store.count("basil@seed")==0)
		assert(store.data.placed[0].growth.started_at==1800000000)
	elif args.has("--restart-sell"):
		assert(store.data.runes==0 and store.data.placed.size()==1)
		assert(Growth.state("basil",Growth.age_days(store.data.placed[0],clock.at)).stage==4)
		assert(store.harvest(0))
		for unit in 3: assert(store.sell_harvest("basil"))
		assert(store.data.runes==6 and store.data.harvest_stock.basil==0)
	else:
		assert(store.data.runes==6 and not store.harvest(0))
		assert(store.buy("basil@seed") and store.data.runes==1)
		assert(store.place("basil@seed",Vector2(4,60),0))
		assert(store.data.placed.size()==2 and store.count("basil@seed")==0)
		assert(Growth.age_days(store.data.placed[1],clock.at)==0)
	print("PASS separate-process seed cycle: "+str(args))
	quit()


func verify_failed_save() -> void:
	var file := FileAccess.open("user://blocked-parent",FileAccess.WRITE)
	file.store_string("unchanged sentinel")
	file.close()
	var store := Store.new("user://blocked-parent/market.json")
	var before := store.data.duplicate(true)
	assert(not store.buy("basil@seed") and store.data==before)
	assert(FileAccess.get_file_as_string("user://blocked-parent")=="unchanged sentinel")
