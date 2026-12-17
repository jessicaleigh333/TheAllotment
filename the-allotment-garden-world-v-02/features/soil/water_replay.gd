extends RefCounted
## UTC-hour canonical integration with explicit forcing/event boundaries.
## A partial-hour inspection is projected from the saved checkpoint, never committed
## as a new integration boundary. Frequent reads therefore do not change physics.
const Inputs := preload("res://features/soil/water_inputs.gd")
const Balance := preload("res://features/soil/water_balance.gd")
const MAX_HISTORY := 4096
const MAX_EVENTS := 256
const MAX_STEPS := 256
var error := ""
var reader := Inputs.new()

func _init(development: bool = false) -> void:
	reader.allow_development = development

func create(id: String, parameters: Dictionary, water_l: Array, at_utc: int, history: Array) -> Dictionary:
	var state := {"version":1,"cell_id":id,"parameters":parameters.duplicate(true),"water_l":water_l.duplicate(),
		"at_utc":at_utc,"initial_water_l":0.0,"totals":Balance.empty_totals(),"history":history.duplicate(true),
		"irrigations":[],"last_irrigation_utc":-1}
	for amount in water_l:
		if not Inputs.finite(amount):
			error = "Initial soil water is unknown or invalid."
			return {}
		state.initial_water_l += amount
	return state if validate(state) else {}

func validate(value: Variant) -> bool:
	error = ""
	if not value is Dictionary or value.get("version")!=1 or not value.get("cell_id") is String or value.cell_id.is_empty() or value.cell_id.length()>128:
		error = "Malformed soil-water state/version/identity."
		return false
	var soil := reader.soil(value.get("parameters"))
	if soil==null:
		error = reader.error
		return false
	if not Balance.valid_water(soil,value.get("water_l")) or not Inputs.whole(value.get("at_utc"),0,253402300799) or not Inputs.finite(value.get("initial_water_l")) or value.initial_water_l<0:
		error = "Invalid soil-water volume/checkpoint."
		return false
	if not value.get("totals") is Dictionary:
		error = "Missing water conservation ledger."
		return false
	for key in Balance.TOTAL_KEYS:
		if not Inputs.number(value.totals,key,0,1e18):
			error = "Invalid water conservation total: "+key
			return false
	var scale: float = value.initial_water_l+value.totals.rain_l+value.totals.capillary_l+value.totals.irrigation_l
	if absf(residual(value))>maxf(.000001,scale*4e-14):
		error = "Soil-water conservation ledger does not balance."
		return false
	if not value.get("history") is Array or value.history.size()>MAX_HISTORY or not value.get("irrigations") is Array or value.irrigations.size()>MAX_EVENTS or not Inputs.whole(value.get("last_irrigation_utc"),-1,253402300799):
		error = "Malformed or oversized forcing/event history."
		return false
	var previous := -1
	for raw in value.history:
		var forcing := reader.forcing(raw,soil)
		if forcing==null or forcing.start_utc<previous:
			error = reader.error if forcing==null else "Weather intervals overlap or are not ordered."
			return false
		previous = forcing.end_utc
	previous = -1
	for event in value.irrigations:
		if not event is Dictionary or not Inputs.whole(event.get("at_utc"),value.at_utc,253402300799) or event.at_utc<=previous or event.at_utc>value.last_irrigation_utc or not Inputs.number(event,"gross_l",0,1e12) or not Inputs.number(event,"efficiency",0,1) or event.efficiency<=0:
			error = "Invalid, duplicate or reordered irrigation event."
			return false
		previous = event.at_utc
	return true

static func residual(state: Dictionary) -> float:
	var water := 0.0
	for amount in state.water_l: water += amount
	var totals: Dictionary = state.totals
	return state.initial_water_l+totals.rain_l+totals.capillary_l+totals.irrigation_l-totals.delivery_loss_l-totals.runoff_l-totals.drainage_l-totals.et_l-water

static func _accumulate(state: Dictionary, result: Dictionary) -> void:
	state.water_l = result.water_l
	for key in Balance.TOTAL_KEYS: state.totals[key] += result.totals[key]

func _at(history: Array[Inputs.Forcing], at: int, left_limit: bool = false) -> Inputs.Forcing:
	# Binary search bounds replay cost; history size does not multiply every step.
	var low := 0
	var high := history.size()
	while low<high:
		var middle := (low+high)/2
		if history[middle].start_utc<=at: low = middle+1
		else: high = middle
	if low>0 and at<history[low-1].end_utc: return history[low-1]
	if left_limit and low>0 and at==history[low-1].end_utc: return history[low-1]
	return null

func advance(value: Dictionary, until_utc: int, budget: int = MAX_STEPS) -> Dictionary:
	if not validate(value): return {"ok":false,"reason":error}
	if not Inputs.whole(until_utc,0,253402300799) or budget<1 or budget>MAX_STEPS: return {"ok":false,"reason":"Invalid replay target/budget."}
	var state := value.duplicate(true)
	if until_utc<state.at_utc:
		return {"ok":true,"state":state,"projection":state.duplicate(true),"complete":true,"steps":0,"reason":"Clock rollback: retained the later checkpoint; no water or time replayed."}
	var soil := reader.soil(state.parameters)
	var history: Array[Inputs.Forcing] = []
	for raw in state.history: history.append(reader.forcing(raw,soil))
	var steps := 0
	while true:
		var at: int = state.at_utc
		if not state.irrigations.is_empty() and int(state.irrigations[0].at_utc)==at:
			if steps>=budget: break
			var forcing := _at(history,at,true)
			if forcing==null: return _pending(state,steps,"Quantitative weather is missing at the watering event.")
			var event: Dictionary = state.irrigations.pop_front()
			_accumulate(state,Balance.irrigate(soil,state.water_l,event.gross_l,event.efficiency,forcing.frozen))
			steps += 1
		if at==until_utc:
			return {"ok":true,"state":state,"projection":state.duplicate(true),"complete":true,"steps":steps,"reason":""}
		if steps>=budget: break
		var forcing := _at(history,at)
		if forcing==null: return _pending(state,steps,"Quantitative weather/plant history has a gap; elapsed time was not skipped.")
		var boundary := mini((floori(at/3600.0)+1)*3600,forcing.end_utc)
		if not state.irrigations.is_empty(): boundary = mini(boundary,int(state.irrigations[0].at_utc))
		var end := mini(boundary,until_utc)
		var result := Balance.step(soil,state.water_l,forcing,end-at)
		if not result.ok: return result
		steps += 1
		if boundary>until_utc:
			var projected := state.duplicate(true)
			_accumulate(projected,result)
			projected.at_utc = until_utc
			return {"ok":true,"state":state,"projection":projected,"complete":true,"steps":steps,"reason":"Partial interval projected; canonical checkpoint retained."}
		_accumulate(state,result)
		state.at_utc = end
	return _pending(state,steps,"Catch-up budget reached; remaining real time will resume from the checkpoint.")

func _pending(state: Dictionary, steps: int, reason: String) -> Dictionary:
	return {"ok":true,"state":state,"projection":state.duplicate(true),"complete":false,"steps":steps,"reason":reason}

func irrigate(value: Dictionary, at_utc: int, gross_l: float, efficiency: float) -> Dictionary:
	if not validate(value): return {"ok":false,"reason":error}
	if not Inputs.whole(at_utc,value.at_utc,253402300799) or at_utc<=value.last_irrigation_utc or not is_finite(gross_l) or gross_l<0 or gross_l>1e12 or not is_finite(efficiency) or efficiency<=0 or efficiency>1 or value.irrigations.size()>=MAX_EVENTS:
		return {"ok":false,"reason":"Duplicate/rollback irrigation, invalid amount/efficiency or full event queue."}
	# Require complete input coverage before accepting a new real watering event.
	var before := advance(value,at_utc)
	if not before.ok or not before.complete: return {"ok":false,"reason":before.get("reason","Watering needs complete quantitative history.")}
	var state: Dictionary = before.state
	state.irrigations.append({"at_utc":at_utc,"gross_l":gross_l,"efficiency":efficiency})
	state.last_irrigation_utc = at_utc
	var result := advance(state,at_utc)
	if not result.ok or not result.complete: return {"ok":false,"reason":result.get("reason","Watering needs complete quantitative history.")}
	return result
