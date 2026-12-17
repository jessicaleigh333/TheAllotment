extends RefCounted
## Pure FAO-56-inspired finite bucket. No clocks, saves, weather guesses or growth changes.
const Inputs := preload("res://features/soil/water_inputs.gd")
const DAY := 86400.0
const TOTAL_KEYS := ["rain_l","capillary_l","irrigation_l","delivery_loss_l","runoff_l","drainage_l","et_l"]

static func empty_totals() -> Dictionary:
	var result := {}
	for key in TOTAL_KEYS: result[key] = 0.0
	return result

static func capacity(soil: Inputs.Soil, index: int, theta: float) -> float:
	return soil.area_m2*soil.layers[index].depth_m*1000.0*theta

static func valid_water(soil: Inputs.Soil, water: Variant) -> bool:
	if not water is Array or water.size()!=soil.layers.size(): return false
	for i in water.size():
		if not Inputs.finite(water[i]) or water[i]<0 or water[i]>capacity(soil,i,soil.layers[i].theta_sat)+.00000001: return false
	return true

static func available(soil: Inputs.Soil, water: Array, root_depth_m: float) -> Dictionary:
	var remaining := root_depth_m
	var accessible: Array[float] = []
	var fractions: Array[float] = []
	var taw := 0.0
	var stored := 0.0
	for i in soil.layers.size():
		var layer := soil.layers[i]
		var fraction := clampf(remaining/layer.depth_m,0,1)
		remaining -= layer.depth_m
		var fc := capacity(soil,i,layer.theta_fc)
		var wp := capacity(soil,i,layer.theta_wp)
		var amount := maxf(0,float(water[i])-wp)*fraction
		accessible.append(amount)
		fractions.append(fraction)
		taw += (fc-wp)*fraction
		stored += minf(amount,(fc-wp)*fraction)
	return {"layers_l":accessible,"fractions":fractions,"taw_l":taw,"available_l":stored,"depletion_l":maxf(0,taw-stored)}

static func demand(soil: Inputs.Soil, water: Array, crop: Inputs.Demand, et0_mm_day: float) -> Dictionary:
	var roots := available(soil,water,crop.root_depth_m)
	var raw: float = roots.taw_l*crop.depletion_fraction
	var ks := 1.0 if roots.depletion_l<=raw else clampf((roots.taw_l-roots.depletion_l)/(roots.taw_l-raw),0,1)
	var coefficient := ks*crop.kc
	if crop.dual: coefficient = ks*crop.kcb+crop.ke*crop.mulch_evaporation_factor
	return {"ks":ks,"taw_mm":roots.taw_l/soil.area_m2,"raw_mm":raw/soil.area_m2,
		"depletion_mm":roots.depletion_l/soil.area_m2,"etc_mm_day":(crop.kcb+crop.ke if crop.dual else crop.kc)*et0_mm_day,
		"eta_mm_day":coefficient*et0_mm_day,"demand_l_day":coefficient*et0_mm_day*soil.area_m2*crop.area_fraction,
		"root_demand_l_day":ks*(crop.kcb if crop.dual else crop.kc)*et0_mm_day*soil.area_m2*crop.area_fraction,
		"evaporation_l_day":crop.ke*crop.mulch_evaporation_factor*et0_mm_day*soil.area_m2*crop.area_fraction if crop.dual else 0.0,
		"roots_l":roots.layers_l,"root_fractions":roots.fractions}

static func refill_l(soil: Inputs.Soil, water: Array, efficiency: float) -> float:
	if not is_finite(efficiency) or efficiency<=0 or efficiency>1: return NAN
	var refill := 0.0
	for i in soil.layers.size(): refill += maxf(0,capacity(soil,i,soil.layers[i].theta_fc)-float(water[i]))
	return refill/efficiency

static func _add(soil: Inputs.Soil, water: Array, litres: float, start: int = 0, stop_at_fc: bool = false) -> float:
	var excess := litres
	for i in range(start,water.size()):
		var limit := capacity(soil,i,soil.layers[i].theta_fc if stop_at_fc else soil.layers[i].theta_sat)
		var moved := minf(excess,maxf(0,limit-float(water[i])))
		water[i] += moved
		excess -= moved
	return excess

static func irrigate(soil: Inputs.Soil, water: Array, gross_l: float, efficiency: float, frozen: bool) -> Dictionary:
	if not valid_water(soil,water) or not is_finite(gross_l) or gross_l<0 or not is_finite(efficiency) or efficiency<=0 or efficiency>1: return {"ok":false,"reason":"Invalid irrigation input."}
	var next := water.duplicate()
	var totals := empty_totals()
	totals.irrigation_l = gross_l
	totals.delivery_loss_l = gross_l*(1-efficiency)
	var delivered := gross_l*efficiency
	# Explicit instantaneous hand-watering impulse; runoff is not silently discarded.
	totals.runoff_l = delivered if frozen else _add(soil,next,delivered)
	return {"ok":true,"water_l":next,"totals":totals}

static func step(soil: Inputs.Soil, water: Array, forcing: Inputs.Forcing, seconds: int) -> Dictionary:
	if not valid_water(soil,water) or seconds<=0 or seconds>86400: return {"ok":false,"reason":"Invalid water state or time step."}
	var next := water.duplicate()
	var totals := empty_totals()
	var days := seconds/DAY
	totals.rain_l = forcing.rain_mm_day*soil.area_m2*days
	totals.capillary_l = forcing.capillary_mm_day*soil.area_m2*days
	if forcing.frozen:
		totals.runoff_l = totals.rain_l+totals.capillary_l
		return {"ok":true,"water_l":next,"totals":totals,"plant_et_l":{},"frozen":true}
	var infiltration := minf(totals.rain_l,soil.infiltration_mm_day*soil.area_m2*days)
	totals.runoff_l = totals.rain_l-infiltration+_add(soil,next,infiltration)
	# Capillary supply enters the bottom layer; rejected supply exits as drainage.
	totals.drainage_l += _add(soil,next,totals.capillary_l,next.size()-1)
	# All demands see the same initial reservoir. Scale simultaneous layer claims
	# to available water, rather than letting the first plant empty its own copy.
	var requests := []
	var claims: Array[float] = []
	claims.resize(next.size())
	claims.fill(0.0)
	var extraction_fractions: Array[float] = []
	extraction_fractions.resize(next.size())
	extraction_fractions.fill(0.0)
	var covered := 0.0
	for crop in forcing.demands:
		covered += crop.area_fraction
		var rate := demand(soil,next,crop,forcing.et0_mm_day)
		var roots: Array = rate.roots_l
		var accessible := 0.0
		for value in roots: accessible += value
		var wanted: float = minf(rate.root_demand_l_day*days,accessible)
		var allocations: Array[float] = []
		for i in roots.size():
			var amount: float = wanted*roots[i]/accessible if accessible>0 else 0.0
			allocations.append(amount)
			claims[i] += amount
			if amount>0: extraction_fractions[i] = maxf(extraction_fractions[i],rate.root_fractions[i])
		# Dual-coefficient evaporation is a surface loss, separate from roots.
		var evaporation: float = rate.evaporation_l_day*days
		allocations[0] += evaporation
		claims[0] += evaporation
		if evaporation>0: extraction_fractions[0] = 1
		requests.append({"plant_uid":crop.plant_uid,"allocations":allocations})
	var bare := forcing.et0_mm_day*soil.bare_soil_ke*soil.mulch_evaporation_factor*maxf(0,1-covered)*soil.area_m2*days
	claims[0] += bare
	if bare>0: extraction_fractions[0] = 1
	var scales: Array[float] = []
	for i in next.size():
		var available_l := maxf(0,float(next[i])-capacity(soil,i,soil.layers[i].theta_wp))*extraction_fractions[i]
		var scale := minf(1,available_l/claims[i]) if claims[i]>0 else 0.0
		scales.append(scale)
		var loss := claims[i]*scale
		next[i] -= loss
		totals.et_l += loss
	var by_plant := {}
	for request in requests:
		var actual := 0.0
		for i in scales.size(): actual += request.allocations[i]*scales[i]
		by_plant[request.plant_uid] = actual
	# Store above-FC water separately in the layer's absolute volume. Drainage is
	# rate-limited, transferred down once, and counted only when it leaves the column.
	for i in next.size():
		var excess := maxf(0,float(next[i])-capacity(soil,i,soil.layers[i].theta_fc))
		var drained := minf(excess,soil.layers[i].drainage_mm_day*soil.area_m2*days)
		next[i] -= drained
		totals.drainage_l += _add(soil,next,drained,i+1)
	return {"ok":true,"water_l":next,"totals":totals,"plant_et_l":by_plant,"frozen":false}

static func penman_monteith(data: Dictionary) -> Dictionary:
	for key in ["net_radiation_mj_m2_day","soil_heat_mj_m2_day","temperature_c","wind_2m_m_s","es_kpa","ea_kpa","delta_kpa_c","gamma_kpa_c"]:
		if not Inputs.finite(data.get(key)): return {"ok":false,"reason":"Unknown atmospheric input: "+key,"et0_mm_day":null}
	if not Inputs.number(data,"temperature_c",-100,60) or not Inputs.number(data,"wind_2m_m_s",0,100) or not Inputs.number(data,"ea_kpa",0,data.es_kpa) or data.es_kpa<0 or data.delta_kpa_c<=0 or data.gamma_kpa_c<=0:
		return {"ok":false,"reason":"Invalid atmospheric range.","et0_mm_day":null}
	for key in ["net_radiation_mj_m2_day","soil_heat_mj_m2_day"]:
		if absf(data[key])>1000: return {"ok":false,"reason":"Atmospheric energy input exceeds supported range.","et0_mm_day":null}
	if maxf(data.es_kpa,maxf(data.delta_kpa_c,data.gamma_kpa_c))>100: return {"ok":false,"reason":"Atmospheric pressure input exceeds supported range.","et0_mm_day":null}
	var denominator: float = data.delta_kpa_c+data.gamma_kpa_c*(1+.34*data.wind_2m_m_s)
	var numerator: float = .408*data.delta_kpa_c*(data.net_radiation_mj_m2_day-data.soil_heat_mj_m2_day)+data.gamma_kpa_c*(900.0/(data.temperature_c+273))*data.wind_2m_m_s*(data.es_kpa-data.ea_kpa)
	return {"ok":true,"et0_mm_day":maxf(0,numerator/denominator),"model":"FAO-56 daily Penman-Monteith; condensation excluded"}
