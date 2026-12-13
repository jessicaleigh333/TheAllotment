extends SceneTree
const Store := preload("res://features/market/market_store.gd")
const Replay := Store.Soil.Replay

func _initialize() -> void:
	call_deferred("verify")

func verify() -> void:
	var fixture: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/water_balance.v1.json"))
	assert(not Store.Soil.enabled(),"Preview must default off")
	var store := Store.new("user://soil-runtime-test.json")
	assert(store.buy("bench"))
	assert(store.place("basil@seed",Vector2(4,55),0))
	var plant: Dictionary = store.data.placed[0].duplicate(true)
	fixture.forcing.demands[0].plant_uid = plant.uid
	var replay := Replay.new(true)
	var cell := replay.create("fixture:runtime-cell",fixture.parameters,fixture.water_l,0,[fixture.forcing])
	assert(not cell.is_empty(),replay.error)
	var before := FileAccess.get_file_as_bytes(store.path)
	assert(not store.add_soil_cell(cell))
	assert(FileAccess.get_file_as_bytes(store.path)==before)
	assert(not store.data.has("soil_water"),"Legacy saves must not acquire automatic cells")
	ProjectSettings.set_setting("development/soil_water_preview",true)
	assert(Store.Soil.enabled())
	assert(store.add_soil_cell(cell),store.last_error)
	assert(not store.add_soil_cell(cell),"An existing reservoir must not be overwritten/reinitialized")
	assert(store.data.placed[0]==plant and store.data.owned.bench==1)
	assert(Store.Soil.diagnostic(store.data,plant.uid,99999).contains("shared storage"))
	assert(store.irrigate_soil_cell(cell.cell_id,5432,10,.8),store.last_error)
	assert(store.soil_result.complete)
	assert(store.data.soil_water.cells[cell.cell_id].totals.irrigation_l==10)
	assert(not store.irrigate_soil_cell(cell.cell_id,5432,10,.8))
	assert(store.advance_soil_cell(cell.cell_id,86400,2))
	assert(not store.soil_result.complete,"A budget must not skip remaining real time")
	while not store.soil_result.complete:
		assert(store.advance_soil_cell(cell.cell_id,86400,2))
	var saved: Dictionary = store.data.soil_water.duplicate(true)
	assert(absf(Replay.residual(saved.cells[cell.cell_id]))<.000001)
	assert(store.data.placed[0]==plant)
	# Normal Water remains the legacy care path in this explicitly labelled shadow
	# increment; no invented litre amount is inferred from a 100% UI observation.
	assert(store.water(0))
	assert(store.data.placed[0].growth==plant.growth)
	assert(store.data.soil_water==saved)
	ProjectSettings.set_setting("development/soil_water_preview",false)
	var reread := Store.new(store.path)
	assert(reread.readable and reread.data.soil_water==JSON.parse_string(JSON.stringify(saved)))
	assert(not reread.advance_soil_cell(cell.cell_id,172800))
	assert(reread.buy("lantern"),"Preview-off saves must retain the ledger during unrelated gameplay")
	assert(Store.new(store.path).data.soil_water==reread.data.soil_water)
	ProjectSettings.set_setting("development/soil_water_preview",true)
	var stale := Store.new(store.path)
	var other := Store.new(store.path)
	assert(other.buy("rose"))
	before = FileAccess.get_file_as_bytes(store.path)
	assert(not stale.advance_soil_cell(cell.cell_id,172800) and stale.last_error.contains("garden changed"))
	assert(FileAccess.get_file_as_bytes(store.path)==before)
	reread = Store.new(store.path)
	# A malformed replacement cannot destroy the last good file.
	before = FileAccess.get_file_as_bytes(store.path)
	var corrupt: Dictionary = reread.data.duplicate(true)
	corrupt.soil_water.cells[cell.cell_id].water_l[0] += 1
	assert(not reread._commit(corrupt))
	assert(FileAccess.get_file_as_bytes(store.path)==before)
	ProjectSettings.set_setting("development/soil_water_preview",true)
	var world = load("res://main.tscn").instantiate()
	root.add_child(world)
	await process_frame
	var session = world.market_garden
	assert(session.begin("basil@seed","garden"))
	assert(session.place_at(Vector2(4,55)))
	session.finish()
	var menu = world.plant_actions
	menu.selected = Store.new().data.placed[0]
	menu.display()
	assert(menu.message.text.contains("Water model fallback"))
	assert(menu.message.text.contains("not recorded"))
	assert(menu.message.text.contains("uncalibrated estimate"))
	ProjectSettings.set_setting("development/soil_water_preview",false)
	menu.display()
	assert(not menu.message.text.contains("Water model fallback"))
	world.free()
	print("PASS soil runtime: default-off flag, legacy saves, atomic ledger persistence, duplicate guards, unchanged growth/inventory, shadow watering distinction and real care UI fallback")
	quit()
