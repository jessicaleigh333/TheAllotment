extends SceneTree
## Run through check_creator: real editor and official writes use disposable fixtures.
const Store := preload("res://features/market/market_store.gd")
const Model := preload("res://features/market/item_model.tscn")

func _initialize() -> void:
	call_deferred("verify")

func dimension_fields(editor: Node) -> int:
	var count := 0
	for field in editor.find_children("*","SpinBox",true,false):
		if field.get_meta("recipe_field","") in ["width","height","depth"]: count += 1
	return count

func verify() -> void:
	assert(not Store.Profiles.new().create("Creator scale acceptance").is_empty())
	var world = load("res://main.tscn").instantiate()
	root.add_child(world)
	await process_frame
	var hud = world.get_node("GameHUD")
	hud._open_market("inventory")
	var screen = hud.market_screen
	screen.create_button.pressed.emit()
	assert(dimension_fields(screen.editor)==3,"Nonliving authoring lost dimension controls")
	screen._edit("basil@seed")
	assert(dimension_fields(screen.editor)==0,"Living templates expose arbitrary dimensions")
	var recipe: Dictionary = screen.editor.draft.duplicate(true)
	var before := FileAccess.get_file_as_bytes(Store.Catalog.Authoring.PATH)
	# Neither a modified draft nor a direct authoring call can resize a plant.
	screen.editor.draft.height = 40
	screen.editor.preview()
	assert(is_equal_approx(screen.preview_model.mesh_bounds().size.y,Store.Growth.state("basil",0).height))
	screen.editor.save(true)
	assert(screen.editor!=null and screen.status.text.contains("species dimensions"))
	assert(FileAccess.get_file_as_bytes(Store.Catalog.Authoring.PATH)==before)
	var writer := Store.Catalog.Authoring.new()
	assert(writer.save(screen.editor.draft,"","",Store.Catalog.source_ids()).is_empty())
	assert(FileAccess.get_file_as_bytes(Store.Catalog.Authoring.PATH)==before)
	screen._edit("basil@seed")
	screen.editor.save(true)
	var herb: String = screen.selected
	assert(herb.begins_with("design_"),"Plant metadata authoring must remain unrestricted")
	assert(Store.Growth.species(herb)=="basil" and Store.Growth.starting_stage(herb)==0)
	assert(Store.Stack.size(herb).is_equal_approx(Store.Stack.original_size("basil")))
	assert(Store.Catalog.by_id(herb).radius==Store.Catalog.original("basil@seed").radius)
	var physical: Array = Store.Catalog.master_record(herb).physical.dimensions_m
	assert(Vector3(physical[0],physical[1],physical[2]).is_equal_approx(Store.Stack.original_size("basil")))
	screen._edit("straw_hat")
	assert(dimension_fields(screen.editor)==0,"A fitted wearable is not a scalable garden object")
	screen.editor.draft.width = 30
	screen.editor.save(true)
	assert(screen.editor!=null and screen.status.text.contains("wearables fit"))
	# Keep legacy raw recipes readable and unchanged, but ignore their old living scales.
	var store := Store.new()
	var legacy_id := "design_"+"b".repeat(24)
	var legacy := recipe.duplicate(true)
	legacy.merge({"width":.01,"height":40,"depth":.01},true)
	var next := store.data.duplicate(true)
	next.designs = {legacy_id:legacy}
	next.owned[legacy_id] = 1
	assert(store._commit(next))
	store = Store.new()
	assert(store.readable and store.data.designs[legacy_id].height==40)
	assert(Store.Stack.size(legacy_id).is_equal_approx(Store.Stack.original_size("basil")))
	# Check actual rendered dimensions at each species' own age knots, including woody
	# collision state. This exercises the main helpers together with authored aliases.
	var official := Store.Designs.active.duplicate(true)
	for plant in Store.Growth.PLANTS:
		var alias := "design_"+"a".repeat(24)
		var forged := legacy.duplicate(true)
		forged.template = plant
		Store.Designs.active[alias] = forged
		var listing := Store.Catalog.by_id(alias)
		assert(listing.radius==Store.Catalog.original(plant).radius)
		assert(Store.Stack.size(alias).is_equal_approx(Store.Stack.original_size(plant)))
		for age in Store.Growth.PLANTS[plant].days:
			var model = Model.instantiate()
			model.item_id = alias
			model.growth_age_days = age
			root.add_child(model)
			var state := Store.Growth.state(plant,age)
			var expected := Vector3(state.width,state.height,state.get("depth",state.width))
			assert(model.mesh_bounds().size.is_equal_approx(expected),plant+" used recipe dimensions")
			assert(not model.has_meta("design_scale"))
			assert(is_equal_approx(model.current_growth_state.height,state.height))
			model.free()
	Store.Designs.active = official
	# Reusing one preview must also clear a previous nonliving collision scale.
	var reused = Model.instantiate()
	reused.item_id = "candle"
	reused.draft = recipe.duplicate(true)
	reused.draft.template = "candle"
	root.add_child(reused)
	assert(reused.has_meta("design_scale"))
	reused.draft = recipe
	reused.rebuild(0)
	assert(not reused.has_meta("design_scale"))
	reused.free()
	world.free()
	print("PASS creator scale: free metadata authoring, protected plant/wearable saves, unchanged legacy recipes, all 16 profiles at five ages, placement footprints and cleared collision scale")
	quit()
