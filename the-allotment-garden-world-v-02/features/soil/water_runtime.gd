extends RefCounted
## Development shadow ledger in the existing atomic market snapshot. No research
## promotion or automatic binding to live climate/growth/legacy watering occurs.
const Replay := preload("res://features/soil/water_replay.gd")
const Inputs := Replay.Inputs
const Balance := Replay.Balance
const MAX_CELLS := 64

static func enabled() -> bool:
	return OS.has_feature("editor") and (ProjectSettings.get_setting("development/soil_water_preview",false)==true or "--soil-water-preview" in OS.get_cmdline_user_args())

static func valid(value: Variant) -> bool:
	if not value is Dictionary or value.get("version")!=1 or not value.get("cells") is Dictionary or value.cells.size()>MAX_CELLS: return false
	# Preserve valid development records when the preview is later disabled.
	var replay := Replay.new(true)
	for id in value.cells:
		if not id is String or not replay.validate(value.cells[id]) or value.cells[id].cell_id!=id: return false
	return true

static func diagnostic(data: Dictionary, plant_uid: String, now: int) -> String:
	for cell in data.get("soil_water",{}).get("cells",{}).values():
		var member := false
		for interval in cell.history:
			for crop in interval.demands:
				if crop.plant_uid==plant_uid: member = true
		if not member: continue
		var total := 0.0
		for amount in cell.water_l: total += amount
		return "Development water ledger · %.3f L shared storage at %s UTC.\n%s\nLegacy care still drives watering; this preview does not change growth or germination." % [total,Time.get_datetime_string_from_unix_time(cell.at_utc),"Quantified checkpoint is behind the current clock." if cell.at_utc<now else "Supplied coefficients require review; this is not a measurement."]
	return "Water model fallback · "+Inputs.legacy_weather({}).reason
