extends RefCounted
## Presentation only. No invented species thresholds or second moisture model.
const GOLD := Color("d0b67e")
const COLORS := {"dry":Color("cd8476"),"approaching":Color("d6b96d"),"adequate":Color("94b78c"),"too_wet":Color("cfa975"),"unknown":GOLD}
static func water(sample: Dictionary) -> Dictionary:
	# Current Growth.conditions supplies only an estimate, without verified bands.
	# Future reviewed providers may supply a verified classification explicitly.
	var state: String=sample.get("water_band","unknown") if sample.get("water_band_verified",false)==true else "unknown"
	if not COLORS.has(state): state="unknown"
	var descriptions: Dictionary={"dry":"Water needed","approaching":"Approaching dry conditions","adequate":"Moisture adequate","too_wet":"Too wet; do not add water","unknown":"Moisture band unknown; Inspect for estimates"}
	return {"state":state,"color":COLORS[state],"mark":{"dry":"!","approaching":"~","adequate":"✓","too_wet":"×","unknown":"?"}[state],"description":descriptions[state],"enabled":state!="too_wet"}

static func harvest(ready: bool) -> Dictionary:
	return {"state":"ready" if ready else "unavailable","color":COLORS.adequate if ready else GOLD,"mark":"✓" if ready else "—","description":"Harvest ready" if ready else "Harvest unavailable","enabled":ready}

static func neutral() -> Dictionary:
	return {"state":"neutral","color":GOLD,"mark":"","description":"","enabled":true}
