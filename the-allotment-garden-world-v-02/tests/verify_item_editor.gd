extends SceneTree
const Store := preload("res://features/market/market_store.gd")

func _initialize() -> void:
	call_deferred("verify")

func verify() -> void:
	assert(not Store.Profiles.new().create("Item workshop").is_empty())
	var world = load("res://main.tscn").instantiate()
	root.add_child(world)
	await process_frame
	var hud = world.get_node("GameHUD")
	hud._open_market("inventory")
	var screen = hud.market_screen
	assert(screen.create_button.visible)
	screen.create_button.pressed.emit()
	var editor = screen.editor
	assert(editor.draft.template=="candle")
	editor.draft.merge({"name":"River wax","height":.31,"color":"ee7755","material":"Wax","price":17,"ingredients":{"lantern":2}},true)
	editor.preview()
	assert(is_equal_approx(screen.preview_model.mesh_bounds().size.y,.31))
	editor.save(true)
	var id: String = screen.selected
	assert(id.begins_with("design_") and screen.card_buttons.has(id))
	screen._edit(id)
	screen.editor.draft.flavor = "Warm evening"
	screen.editor.save(false)
	var store := Store.new()
	assert(store.count(id)==1 and Store.Catalog.by_id(id).flavor=="Warm evening")
	assert(store.buy("lantern"))
	assert(not store.craft(id) and store.count("lantern")==1)
	assert(store.buy("lantern") and store.craft(id))
	assert(store.count("lantern")==0 and store.count(id)==2)
	assert(store.buy(id) and store.data.runes==1233)
	screen._edit("bench")
	screen.editor.draft.name = "Linden bench"
	screen.editor.save(false)
	assert(Store.Catalog.by_id("bench").name=="Linden bench")
	screen._edit("basil@seed")
	screen.editor.save(true)
	var herb: String = screen.selected
	assert(Store.Growth.species(herb)=="basil")
	screen._set_mode("market")
	assert(screen.card_buttons.has(id))
	hud._close()
	var session = world.market_garden
	for pair in [[id,4],[herb,7]]:
		assert(session.begin(pair[0],"garden"))
		assert(session.place_at(Vector2(pair[1],55)))
		session.finish()
	world.free()
	await process_frame
	Store.Designs.active = {}
	world = load("res://main.tscn").instantiate()
	root.add_child(world)
	await process_frame
	var plants = world.market_garden.roots.garden
	assert(plants.get_child(0).item_id==id)
	assert(is_equal_approx(plants.get_child(0).mesh_bounds().size.y,.31))
	assert(plants.get_child(1).current_stage==0)
	assert(Store.new().retrieve(1))
	assert(Store.new().count(herb)==1)
	world.free()
	print("PASS creator, edit, recipe, Market, growth, placement, reload and retrieval")
	quit()
