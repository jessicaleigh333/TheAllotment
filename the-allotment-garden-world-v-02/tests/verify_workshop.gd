extends SceneTree
const Store := preload("res://features/market/market_store.gd")
func _initialize() -> void:
	call_deferred("verify")

func verify() -> void:
	assert(not Store.Profiles.new().create("Workshop").is_empty())
	var world = load("res://main.tscn").instantiate()
	root.add_child(world)
	await process_frame
	var hud = world.get_node("GameHUD")
	hud._open_market("inventory")
	var screen = hud.market_screen
	screen.workshop.pressed.emit()
	screen._trade("apiary")
	var hive = world.market_garden.hive
	assert(is_instance_valid(hive))
	assert(not hive.find_flower({"date":"2026-06-12","condition_index":4},true))
	assert(not hive.find_flower({"date":"2026-06-12","condition_index":0},false))
	assert(hive.find_flower({"date":"2026-06-12","condition_index":0},true))
	assert(not Store.new().harvest_hive())
	hive.next_check = 100
	for bee in hive.bees: bee.visible = true
	hive._process(60)
	screen._trade("collect")
	assert(Store.new().count("honey")==1 and Store.new().count("wax")==1)
	assert(not Store.new().harvest_hive())
	assert(not Store.new().craft("candle"))
	screen._trade("wick")
	screen._trade("pour")
	assert(Store.new().count("candle")==1 and Store.new().count("wax")==0)
	assert(not Store.new().sell_local("candle"))
	screen._trade("stall")
	screen._trade("sale","candle")
	assert(not Store.new().sell_local("candle"))
	assert(Store.new().data.runes==1258)
	world.free()
	await process_frame
	world = load("res://main.tscn").instantiate()
	root.add_child(world)
	await process_frame
	assert(is_instance_valid(world.market_garden.stall))
	assert(is_instance_valid(world.market_garden.hive))
	assert(Store.new().data.receipts.size()==1)
	world.free()
	print("PASS apiary, weather, inputs, manufacture, stock, sale, receipt and restart")
	quit()
