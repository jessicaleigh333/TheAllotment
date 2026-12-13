extends SceneTree
## Two independent processes in a temporary Git checkout; run through check_creator.py.
const Store := preload("res://features/market/market_store.gd")
const Catalog := Store.Catalog
const Official := Catalog.Authoring

func _initialize() -> void:
	call_deferred("verify")

func verify() -> void:
	var writing := OS.get_cmdline_user_args()==PackedStringArray(["write"])
	var profiles := Store.Profiles.new()
	if writing: assert(not profiles.create("Official creator test").is_empty())
	var world = load("res://main.tscn").instantiate()
	root.add_child(world)
	await process_frame
	var hud = world.get_node("GameHUD")
	hud._open_market("inventory")
	var screen = hud.market_screen
	var ids: Array = []
	if writing:
		assert(Official.availability().is_empty(),Official.availability())
		assert(screen.create_button.visible)
		screen.create_button.pressed.emit()
		assert(screen.editor.draft.template=="candle")
		screen.editor.draft.merge({"name":"Honey pillar candle","height":.24,"width":.085,"depth":.085,"color":"edcd87","material":"Wax","brightness":.8,"price":18,"ingredients":{"wax":1,"wick":1}},true)
		screen.editor.save(true)
		var first: String = screen.selected
		assert(first.begins_with("design_") and screen.status.text.begins_with("Saved to official catalog"),screen.status.text)
		assert(screen.card_buttons.has(first))
		var stale := Store.new()
		screen._edit(first)
		screen.editor.draft.description = "A warm honey-colored beeswax pillar for quiet garden evenings."
		screen.editor.save(false)
		assert(screen.selected==first)
		var before := FileAccess.get_file_as_bytes(Official.PATH)
		var stale_recipe: Dictionary = stale.official_snapshot[first].duplicate(true)
		stale_recipe.name = "Must not overwrite"
		assert(stale.save_design(stale_recipe,first).is_empty() and stale.last_error.contains("changed after"))
		assert(FileAccess.get_file_as_bytes(Official.PATH)==before)
		screen._edit(first)
		screen.editor.draft.name = "Rose pillar candle"
		screen.editor.draft.color = "c9848e"
		screen.editor.save(true)
		var second: String = screen.selected
		assert(second!=first and second.begins_with("design_"))
		assert(Catalog.by_id(first).name=="Honey pillar candle")
		assert(Catalog.by_id(second).description==Catalog.by_id(first).description)
		# A non-lighting edit uses the same official catalog and stable original ID.
		screen._edit("bench")
		screen.editor.draft.description = "A timber bench for a peaceful corner of the garden."
		screen.editor.save(false)
		assert(screen.selected=="bench")
		ids = [first,second]
		var file := FileAccess.open("user://official-acceptance-ids.json",FileAccess.WRITE)
		file.store_string(JSON.stringify(ids))
		file.close()
		var store := Store.new()
		assert(store.buy("wax") and store.buy("wick") and store.craft(first),store.last_error)
		assert(store.count("wax")==0 and store.count("wick")==0)
		assert(not store.craft(first))
		assert(store.place(first,Vector2(4,55),0))
		world.market_garden.reload_items()
		before = FileAccess.get_file_as_bytes(Official.PATH)
		var oversized: Dictionary = Store.Designs.active[first].duplicate(true)
		oversized.height = 50
		var protected := Store.new()
		assert(protected.save_design(oversized,first).is_empty() and protected.last_error.contains("placed items"))
		assert(FileAccess.get_file_as_bytes(Official.PATH)==before)
		# Invalid records, cycles, other writer, corrupt file and missing checkout never replace data.
		assert(Store.new().save_design({"template":"candle"},first).is_empty())
		assert(FileAccess.get_file_as_bytes(Official.PATH)==before)
		var bad: Dictionary = Catalog.by_id(first).duplicate(true)
		bad.width = -1
		assert(Store.new().save_design(bad).is_empty())
		bad = Store.Designs.active[first].duplicate(true)
		bad.ingredients = {second:1}
		assert(not Store.new().save_design(bad,first).is_empty())
		var cycle: Dictionary = Store.Designs.active[second].duplicate(true)
		cycle.ingredients = {first:1}
		var unchanged := FileAccess.get_file_as_bytes(Official.PATH)
		assert(Store.new().save_design(cycle,second).is_empty())
		assert(FileAccess.get_file_as_bytes(Official.PATH)==unchanged)
		bad.ingredients = {"wax":1,"wick":1}
		assert(not Store.new().save_design(bad,first).is_empty())
		before = FileAccess.get_file_as_bytes(Official.PATH)
		var lock := ProjectSettings.globalize_path(Official.PATH)+".lock"
		assert(DirAccess.make_dir_absolute(lock)==OK)
		assert(Store.new().save_design(bad).is_empty())
		DirAccess.remove_absolute(lock)
		assert(FileAccess.get_file_as_bytes(Official.PATH)==before)
		var corrupt := FileAccess.open(Official.PATH,FileAccess.WRITE)
		corrupt.store_string("{broken")
		corrupt.close()
		assert(Store.new().save_design(bad).is_empty())
		assert(FileAccess.get_file_as_string(Official.PATH)=="{broken")
		var restore := FileAccess.open(Official.PATH,FileAccess.WRITE)
		restore.store_buffer(before)
		restore.close()
		var git_path := ProjectSettings.globalize_path("res://").trim_suffix("/").get_base_dir().path_join(".git")
		assert(DirAccess.rename_absolute(git_path,git_path+"-hidden")==OK)
		var unavailable := Store.new()
		assert(unavailable.save_design(bad).is_empty() and unavailable.last_error.contains("checkout"))
		assert(DirAccess.rename_absolute(git_path+"-hidden",git_path)==OK)
		assert(FileAccess.get_file_as_bytes(Official.PATH)==before)
	else:
		assert(OS.get_cmdline_user_args()==PackedStringArray(["read"]))
		ids = JSON.parse_string(FileAccess.get_file_as_string("user://official-acceptance-ids.json"))
		assert(ids.size()==2 and ids[0]!=ids[1])
		for id in ids:
			var recipe: Dictionary = Store.Designs.active[id]
			assert(recipe.price==18 and is_equal_approx(recipe.brightness,.8))
			assert(recipe.ingredients.size()==2 and recipe.ingredients.wax==1 and recipe.ingredients.wick==1)
			assert(recipe.description.contains("quiet garden evenings"))
			assert(Catalog.master_record(id).variant_parameters==recipe)
			var model = load("res://features/market/item_model.tscn").instantiate()
			model.item_id = id
			root.add_child(model)
			assert(is_equal_approx(model.mesh_bounds().size.y,.24))
			assert(is_instance_valid(model.get_node("EnchantedGlow/BudgetedGlowLight")))
			assert(is_equal_approx(model.get_node("EnchantedGlow").intensity,.8))
			model.free()
		var store := Store.new()
		assert(store.data.placed.any(func(record): return record.id==ids[0]))
		assert(store.count(ids[1])==1 and store.count(ids[0])==1)
		assert(Catalog.by_id("bench").description=="A timber bench for a peaceful corner of the garden.")
		assert(not store.data.has("designs"),"New authoring must not be stored in player saves")
		# Another profile gets official catalog entries without copying personal designs.
		assert(not profiles.create("Another catalog reader").is_empty())
		screen.store = Store.new()
		screen._set_mode("market")
		assert(screen.card_buttons.has(ids[0]) and screen.card_buttons.has(ids[1]))
		assert(screen.store.buy(ids[1]))
		assert(screen.store.count(ids[1])==1 and screen.store.data.runes==1232)
		# Old designs stay readable, and official edits take priority without erasing them.
		var legacy: Dictionary = screen.store.data.duplicate(true)
		var legacy_id := "design_"+"1".repeat(24)
		legacy.designs = {legacy_id:Store.Designs.active[ids[0]].duplicate(true),ids[0]:Store.Designs.active[ids[0]].duplicate(true)}
		legacy.designs[ids[0]].name = "Old local override"
		legacy.owned[legacy_id] = 1
		assert(screen.store._commit(legacy))
		var reread := Store.new()
		assert(reread.readable and reread.count(legacy_id)==1)
		assert(Catalog.by_id(ids[0]).name=="Honey pillar candle")
		assert(reread.data.designs[ids[0]].name=="Old local override")
		assert(not reread.save_design(Store.Designs.active[legacy_id],legacy_id).is_empty())
		assert(Catalog.official.has(legacy_id))
	world.free()
	print("PASS official catalog ","write: UI create/edit/duplicate, recipe, placement, stale/conflict/corruption guards" if writing else "read: process restart, real model/light, master index, second profile, legacy migration")
	quit()
