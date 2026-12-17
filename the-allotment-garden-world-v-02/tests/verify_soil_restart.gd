extends SceneTree
## Run write/read in separate processes sharing an isolated test profile.
const Store := preload("res://features/market/market_store.gd")

func _initialize() -> void:
	var mode := OS.get_cmdline_user_args()
	var store := Store.new("user://soil-process-restart.json")
	var fixture: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/water_balance.v1.json"))
	var replay := Store.Soil.Replay.new(true)
	var initial := replay.create("fixture:restart-cell",fixture.parameters,fixture.water_l,0,[fixture.forcing])
	if mode==PackedStringArray(["write"]):
		assert(not FileAccess.file_exists(store.path))
		ProjectSettings.set_setting("development/soil_water_preview",true)
		assert(store.add_soil_cell(initial))
		assert(store.irrigate_soil_cell(initial.cell_id,5432,12,.9))
		assert(store.advance_soil_cell(initial.cell_id,172800))
	else:
		assert(mode==PackedStringArray(["read"]))
		assert(not Store.Soil.enabled(),"Another process must not inherit the development flag")
		assert(store.readable and store.data.has("soil_water"))
		var expected := replay.irrigate(initial,5432,12,.9)
		expected = replay.advance(expected.state,172800)
		assert(store.data.soil_water.cells[initial.cell_id]==JSON.parse_string(JSON.stringify(expected.state)))
		assert(not store.irrigate_soil_cell(initial.cell_id,172800,5,1))
		assert(store.buy("bench"))
		assert(Store.new(store.path).data.soil_water==store.data.soil_water)
	print("PASS soil process restart ",mode)
	quit()
