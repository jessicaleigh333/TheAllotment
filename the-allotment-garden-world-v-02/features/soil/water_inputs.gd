extends RefCounted
## Versioned SI input adapter. Null/missing measurements never become numeric zero.
## Review labels describe supplied evidence; this adapter does not grant approval.
const VERSION := 1
const MAX_LAYERS := 16
const MAX_PLANTS := 64
var error := ""
var allow_development := false

class Layer extends RefCounted:
	var depth_m: float
	var theta_wp: float
	var theta_fc: float
	var theta_sat: float
	var drainage_mm_day: float

class Soil extends RefCounted:
	var profile_id: String
	var area_m2: float
	var infiltration_mm_day: float
	var bare_soil_ke: float
	var mulch_evaporation_factor: float
	var layers: Array[Layer] = []
	var evidence: Dictionary

class Demand extends RefCounted:
	var plant_uid: String
	var profile_id: String
	var stage: String
	var root_depth_m: float
	var depletion_fraction: float
	var area_fraction: float
	var kc: float
	var kcb: float
	var ke: float
	var dual: bool
	var mulch_evaporation_factor: float
	var evidence: Dictionary

class Forcing extends RefCounted:
	var start_utc: int
	var end_utc: int
	var et0_mm_day: float
	var rain_mm_day: float
	var capillary_mm_day: float
	var frozen: bool
	var demands: Array[Demand] = []
	var evidence: Dictionary

static func finite(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value))

static func number(data: Dictionary, key: String, low: float, high: float) -> bool:
	return finite(data.get(key)) and data[key]>=low and data[key]<=high

static func whole(value: Variant, low: int, high: int) -> bool:
	return finite(value) and value==floor(value) and value>=low and value<=high

func fail(reason: String) -> Variant:
	error = reason
	return null

func evidence(value: Variant) -> bool:
	if not value is Dictionary: return false
	for key in ["classification","rationale","calibration","review","version","method","context","uncertainty"]:
		if not value.get(key) is String or value[key].is_empty() or value[key].length()>1024: return false
	if value.classification not in ["academic_measurement","technical_standard","practitioner_reference","simulation_estimate","test_fixture"]: return false
	if value.review!="approved_runtime" and not (allow_development and value.review=="development_only"): return false
	if value.review=="approved_runtime" and (value.classification=="test_fixture" or value.calibration!="validated"): return false
	var accessed: Variant = value.get("accessed_on")
	if accessed==null:
		if value.classification not in ["test_fixture","simulation_estimate"]: return false
	elif not accessed is String or accessed.length()!=10 or accessed[4]!="-" or accessed[7]!="-" or not accessed.replace("-","").is_valid_int(): return false
	if not value.get("source_urls") is Array or value.source_urls.size()>16: return false
	if value.source_urls.is_empty() and value.classification not in ["simulation_estimate","test_fixture"]: return false
	for url in value.source_urls:
		if not url is String or not url.begins_with("https://") or url.length()>2048: return false
	return true

func soil(value: Variant) -> Soil:
	if not value is Dictionary or value.get("version")!=VERSION:
		return fail("Unsupported soil input version.")
	if not value.get("profile_id") is String or value.profile_id.is_empty() or value.profile_id.length()>128:
		return fail("A versioned soil profile ID is required.")
	if not evidence(value.get("evidence")): return fail("Soil evidence/review is missing or unsuitable; no coefficients inferred.")
	if value.get("water_regime")!="dryland": return fail("Bog/aquatic or unknown regimes need a specialized water-level model; no dryland fallback applied.")
	for spec in [["area_m2",.000001,1000000],["infiltration_mm_day",0,100000],["bare_soil_ke",0,3],["mulch_evaporation_factor",0,1]]:
		if not number(value,spec[0],spec[1],spec[2]): return fail("Missing or invalid soil input: "+spec[0])
	if not value.get("layers") is Array or value.layers.is_empty() or value.layers.size()>MAX_LAYERS:
		return fail("Soil layers must be explicit and bounded.")
	var result := Soil.new()
	result.profile_id = value.profile_id
	result.area_m2 = value.area_m2
	result.infiltration_mm_day = value.infiltration_mm_day
	result.bare_soil_ke = value.bare_soil_ke
	result.mulch_evaporation_factor = value.mulch_evaporation_factor
	result.evidence = value.evidence.duplicate(true)
	var depth := 0.0
	for data in value.layers:
		if not data is Dictionary: return fail("Malformed soil layer.")
		for key in ["theta_wp","theta_fc","theta_sat"]:
			if not number(data,key,0,1): return fail("Unknown or invalid volumetric water content: "+key)
		if not number(data,"depth_m",.000001,10) or not number(data,"drainage_mm_day",0,100000):
			return fail("Layer depth/drainage is unknown or invalid.")
		if data.theta_wp>=data.theta_fc or data.theta_fc>data.theta_sat:
			return fail("Require wilting point < field capacity <= saturation.")
		var layer := Layer.new()
		layer.depth_m = data.depth_m
		layer.theta_wp = data.theta_wp
		layer.theta_fc = data.theta_fc
		layer.theta_sat = data.theta_sat
		layer.drainage_mm_day = data.drainage_mm_day
		depth += layer.depth_m
		result.layers.append(layer)
	if depth>10: return fail("Soil column exceeds supported depth.")
	return result

func forcing(value: Variant, profile: Soil) -> Forcing:
	if not value is Dictionary or value.get("version")!=VERSION: return fail("Unsupported weather/plant input version.")
	if not whole(value.get("start_utc"),0,253402300799) or not whole(value.get("end_utc"),1,253402300799) or value.end_utc<=value.start_utc:
		return fail("Weather needs a positive explicit UTC interval.")
	if not evidence(value.get("evidence")): return fail("Quantitative weather evidence/review is missing.")
	for key in ["et0_mm_day","rain_mm_day","capillary_mm_day"]:
		if not number(value,key,0,100000): return fail("Unknown or invalid weather input: "+key)
	if not value.get("frozen") is bool: return fail("Explicit frozen-state input required; no temperature rule inferred.")
	if not value.get("demands") is Array or value.demands.size()>MAX_PLANTS: return fail("Malformed plant demand collection.")
	var result := Forcing.new()
	result.start_utc = value.start_utc
	result.end_utc = value.end_utc
	result.et0_mm_day = value.et0_mm_day
	result.rain_mm_day = value.rain_mm_day
	result.capillary_mm_day = value.capillary_mm_day
	result.frozen = value.frozen
	result.evidence = value.evidence.duplicate(true)
	var depth := 0.0
	for layer in profile.layers: depth += layer.depth_m
	var seen := {}
	var fraction := 0.0
	for data in value.demands:
		if not data is Dictionary: return fail("Malformed crop input.")
		for key in ["plant_uid","profile_id","stage"]:
			if not data.get(key) is String or data[key].is_empty() or data[key].length()>128: return fail("Missing crop identity/stage.")
		if data.plant_uid.length()!=24 or not data.plant_uid.is_valid_hex_number() or seen.has(data.plant_uid): return fail("Duplicate or invalid plant instance UID.")
		seen[data.plant_uid] = true
		if not evidence(data.get("evidence")): return fail("Crop coefficients require their own evidence/review.")
		for spec in [["root_depth_m",.000001,depth],["depletion_fraction",0,1],["area_fraction",.000001,1],["mulch_evaporation_factor",0,1]]:
			if not number(data,spec[0],spec[1],spec[2]): return fail("Missing/unsupported crop input: "+spec[0])
		if data.depletion_fraction<=0 or data.depletion_fraction>=1: return fail("Depletion fraction must be strictly between zero and one.")
		if data.get("mode") not in ["single","dual"]: return fail("Choose an explicit single/dual ET model.")
		var demand := Demand.new()
		demand.plant_uid = data.plant_uid
		demand.profile_id = data.profile_id
		demand.stage = data.stage
		demand.root_depth_m = data.root_depth_m
		demand.depletion_fraction = data.depletion_fraction
		demand.area_fraction = data.area_fraction
		demand.mulch_evaporation_factor = data.mulch_evaporation_factor
		demand.dual = data.mode=="dual"
		if demand.dual:
			if not number(data,"kcb",0,3) or not number(data,"ke",0,3): return fail("Dual ET requires explicit Kcb and Ke.")
			demand.kcb = data.kcb
			demand.ke = data.ke
		else:
			if not number(data,"kc",0,3) or demand.mulch_evaporation_factor!=1:
				return fail("Single Kc cannot apply a mulch reduction to all ET; provide reviewed dual coefficients.")
			demand.kc = data.kc
		demand.evidence = data.evidence.duplicate(true)
		fraction += demand.area_fraction
		result.demands.append(demand)
	if fraction>1.000000001: return fail("Overlapping plants cannot each claim the full soil area.")
	result.demands.sort_custom(func(a,b): return a.plant_uid<b.plant_uid)
	return result

static func legacy_weather(weather: Dictionary) -> Dictionary:
	# The existing weather generator supplies probabilities, not water depths or ET0.
	return {"et0_mm_day":null,"rain_mm_day":null,"legacy_weather":weather.duplicate(true),
		"reason":"Rain amount and reference evapotranspiration are not recorded. Existing care remains an uncalibrated estimate."}
