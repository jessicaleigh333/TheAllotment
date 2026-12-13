extends SceneTree
const Inputs := preload("res://features/soil/water_inputs.gd")
const Balance := preload("res://features/soil/water_balance.gd")
const Replay := preload("res://features/soil/water_replay.gd")
var fixture: Dictionary
var reader := Inputs.new()

func _initialize() -> void:
	call_deferred("verify")

func near(a: float, b: float, label: String = "") -> void:
	assert(absf(a-b)<.0000001,label+" actual="+str(a)+" expected="+str(b))

func conserved(initial: Array, result: Dictionary) -> void:
	assert(result.ok)
	var before := 0.0
	var after := 0.0
	for value in initial: before += value
	for value in result.water_l: after += value
	var t: Dictionary = result.totals
	near(before+t.rain_l+t.capillary_l+t.irrigation_l,after+t.runoff_l+t.drainage_l+t.et_l+t.delivery_loss_l,"Water mass")

func verify() -> void:
	fixture = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/water_balance.v1.json"))
	assert(fixture.fixture_only)
	reader.allow_development = true
	var soil := reader.soil(fixture.parameters)
	var forcing := reader.forcing(fixture.forcing,soil)
	assert(soil!=null and forcing!=null)
	var input_copy := JSON.stringify(fixture)
	var crop := forcing.demands[0]
	var rate := Balance.demand(soil,fixture.water_l,crop,5)
	near(rate.taw_mm,60)
	near(rate.raw_mm,30)
	near(rate.depletion_mm,45)
	near(rate.ks,.5)
	near(rate.etc_mm_day,4)
	near(rate.eta_mm_day,2)
	var example := Balance.step(soil,fixture.water_l,forcing,86400)
	near(example.totals.et_l,4)
	near(example.water_l[0],146)
	conserved(fixture.water_l,example)
	near(Balance.refill_l(soil,[240.0],1),0)
	near(Balance.refill_l(soil,[150.0],.75),120)
	assert(is_nan(Balance.refill_l(soil,[150.0],0)))
	# Absolute water at wilting point is retained; dry does not mean no water mass.
	var dry := Balance.step(soil,[120.0],forcing,86400)
	near(dry.water_l[0],120)
	near(dry.totals.et_l,0)
	conserved([120.0],dry)
	var wet := Balance.step(soil,[240.0],forcing,86400)
	assert(wet.totals.et_l>example.totals.et_l)
	conserved([240.0],wet)
	var zero_raw: Dictionary = fixture.forcing.duplicate(true)
	zero_raw.et0_mm_day = 0
	var zero := reader.forcing(zero_raw,soil)
	var unchanged := Balance.step(soil,fixture.water_l,zero,86400)
	assert(unchanged.water_l==fixture.water_l)
	conserved(fixture.water_l,unchanged)
	var rain_raw := zero_raw.duplicate(true)
	rain_raw.rain_mm_day = 500
	var rainy := Balance.step(soil,[240.0],reader.forcing(rain_raw,soil),86400)
	near(rainy.water_l[0],240)
	near(rainy.totals.rain_l,1000)
	assert(rainy.totals.runoff_l>0 and rainy.totals.drainage_l>0)
	conserved([240.0],rainy)
	var slow_raw: Dictionary = fixture.parameters.duplicate(true)
	slow_raw.infiltration_mm_day = 2
	slow_raw.layers[0].drainage_mm_day = 1
	var slow := reader.soil(slow_raw)
	var limited := Balance.step(slow,[360.0],reader.forcing(rain_raw,slow),86400)
	near(limited.totals.runoff_l,1000)
	near(limited.totals.drainage_l,2)
	near(limited.water_l[0],358)
	conserved([360.0],limited)
	var saturated := Balance.irrigate(soil,[350.0],100,.8,false)
	near(saturated.water_l[0],360)
	near(saturated.totals.delivery_loss_l,20)
	near(saturated.totals.runoff_l,70)
	conserved([350.0],saturated)
	var frozen_raw := rain_raw.duplicate(true)
	frozen_raw.frozen = true
	frozen_raw.et0_mm_day = 5
	var frozen := Balance.step(soil,fixture.water_l,reader.forcing(frozen_raw,soil),86400)
	assert(frozen.water_l==fixture.water_l)
	near(frozen.totals.runoff_l,1000)
	conserved(fixture.water_l,frozen)
	conserved(fixture.water_l,Balance.irrigate(soil,fixture.water_l,10,.9,true))
	var dormant_raw: Dictionary = fixture.forcing.duplicate(true)
	dormant_raw.demands[0].stage = "fixture-dormant"
	dormant_raw.demands[0].kc = 0
	near(Balance.step(soil,fixture.water_l,reader.forcing(dormant_raw,soil),86400).totals.et_l,0)
	# Two overlapping plants share a single reservoir and explicitly divide area.
	var pair_raw: Dictionary = fixture.forcing.duplicate(true)
	pair_raw.demands[0].area_fraction = .5
	var second: Dictionary = pair_raw.demands[0].duplicate(true)
	second.plant_uid = "222222222222222222222222"
	pair_raw.demands.append(second)
	var shared := Balance.step(soil,fixture.water_l,reader.forcing(pair_raw,soil),86400)
	near(shared.totals.et_l,4)
	near(shared.plant_et_l.values()[0],2)
	near(shared.plant_et_l.values()[1],2)
	conserved(fixture.water_l,shared)
	pair_raw.demands.reverse()
	assert(Balance.step(soil,fixture.water_l,reader.forcing(pair_raw,soil),86400)==shared)
	pair_raw.demands[0].area_fraction = 1
	assert(reader.forcing(pair_raw,soil)==null)
	# Mulch changes Ke surface loss only. It cannot suppress all single-Kc ET.
	var dual_raw: Dictionary = fixture.forcing.duplicate(true)
	dual_raw.demands[0].merge({"mode":"dual","kcb":.6,"ke":.2},true)
	var dual := Balance.step(soil,[240.0],reader.forcing(dual_raw,soil),86400)
	near(dual.totals.et_l,8)
	dual_raw.demands[0].mulch_evaporation_factor = .25
	var mulched := Balance.step(soil,[240.0],reader.forcing(dual_raw,soil),86400)
	near(mulched.totals.et_l,6.5)
	conserved([240.0],mulched)
	var invalid_mulch: Dictionary = fixture.forcing.duplicate(true)
	invalid_mulch.demands[0].mulch_evaporation_factor = .25
	assert(reader.forcing(invalid_mulch,soil)==null)
	# Root expansion exposes existing deep storage without creating water.
	var layered_raw: Dictionary = fixture.parameters.duplicate(true)
	layered_raw.layers.append(layered_raw.layers[0].duplicate(true))
	var layered := reader.soil(layered_raw)
	var layers := [150.0,200.0]
	var shallow := Balance.available(layered,layers,.4)
	var deep := Balance.available(layered,layers,.8)
	near(shallow.available_l,30)
	near(deep.available_l,110)
	assert(layers==[150.0,200.0])
	var shallow_raw: Dictionary = fixture.forcing.duplicate(true)
	shallow_raw.et0_mm_day = 100000
	shallow_raw.demands[0].root_depth_m = .1
	var shallow_result := Balance.step(layered,layers,reader.forcing(shallow_raw,layered),86400)
	assert(shallow_result.totals.et_l<=7.5000001)
	near(shallow_result.water_l[1],200)
	conserved(layers,shallow_result)
	var shallow_pair := shallow_raw.duplicate(true)
	shallow_pair.demands[0].area_fraction = .5
	var shallow_other: Dictionary = shallow_pair.demands[0].duplicate(true)
	shallow_other.plant_uid = "333333333333333333333333"
	shallow_pair.demands.append(shallow_other)
	var shared_shallow := Balance.step(layered,layers,reader.forcing(shallow_pair,layered),86400)
	assert(shared_shallow.totals.et_l<=7.5000001,"Overlapping shallow roots duplicated accessible water")
	conserved(layers,shared_shallow)
	var drainage_raw := zero_raw.duplicate(true)
	drainage_raw.capillary_mm_day = 100
	conserved([350.0,350.0],Balance.step(layered,[350.0,350.0],reader.forcing(drainage_raw,layered),86400))
	var changed_soil_raw: Dictionary = fixture.parameters.duplicate(true)
	changed_soil_raw.layers[0].theta_wp = .1
	changed_soil_raw.layers[0].theta_fc = .4
	var changed_soil := reader.soil(changed_soil_raw)
	var changed := Balance.step(changed_soil,fixture.water_l,reader.forcing(fixture.forcing,changed_soil),86400)
	assert(not is_equal_approx(changed.totals.et_l,example.totals.et_l))
	conserved(fixture.water_l,changed)
	# Missing, qualitative, non-finite, unsupported and unreviewed data fail closed.
	for bad in [null,NAN,INF,-1,"Moderate"]:
		var broken: Dictionary = fixture.forcing.duplicate(true)
		broken.et0_mm_day = bad
		assert(reader.forcing(broken,soil)==null)
	for field in ["theta_wp","theta_fc","theta_sat","depth_m","drainage_mm_day"]:
		var broken: Dictionary = fixture.parameters.duplicate(true)
		broken.layers[0][field] = null
		assert(reader.soil(broken)==null)
	for regime in ["bog","aquatic",null]:
		var broken: Dictionary = fixture.parameters.duplicate(true)
		broken.water_regime = regime
		assert(reader.soil(broken)==null)
	assert(Inputs.new().soil(fixture.parameters)==null,"Fixture coefficients must never gain runtime approval")
	var bad_review: Dictionary = fixture.parameters.duplicate(true)
	bad_review.evidence.review = "unreviewed"
	assert(reader.soil(bad_review)==null)
	var duplicate: Dictionary = fixture.forcing.duplicate(true)
	duplicate.demands.append(duplicate.demands[0].duplicate(true))
	assert(reader.forcing(duplicate,soil)==null)
	var unsupported_depth: Dictionary = fixture.forcing.duplicate(true)
	unsupported_depth.demands[0].root_depth_m = .8
	assert(reader.forcing(unsupported_depth,soil)==null)
	var unknown := Inputs.legacy_weather({"rain_chance":90,"condition_index":4})
	assert(unknown.rain_mm_day==null and unknown.et0_mm_day==null)
	var atmosphere := {"net_radiation_mj_m2_day":15,"soil_heat_mj_m2_day":0,"temperature_c":25,"wind_2m_m_s":2,"es_kpa":3.168,"ea_kpa":1.9,"delta_kpa_c":.188,"gamma_kpa_c":.066}
	var pm := Balance.penman_monteith(atmosphere)
	assert(pm.ok)
	near(pm.et0_mm_day,5.540879237744852)
	atmosphere.ea_kpa = null
	assert(Balance.penman_monteith(atmosphere).et0_mm_day==null)
	assert(JSON.stringify(fixture)==input_copy,"Pure balance mutated source inputs")
	verify_varied_balance()
	verify_replay(soil)
	print("PASS water balance: SI numerical fixture, conserved shared layers, dry/saturated/frozen/rain/drainage/capillary bounds, roots, mulch, evidence, unknowns and bounded deterministic UTC replay")
	quit()

func verify_varied_balance() -> void:
	# Deterministic property fixtures exercise accounting without mirroring the
	# implementation's internal flux-allocation algorithm.
	var random := RandomNumberGenerator.new()
	random.seed = 600074
	for i in 400:
		var raw: Dictionary = fixture.parameters.duplicate(true)
		raw.area_m2 = random.randf_range(.01,30)
		raw.infiltration_mm_day = random.randf_range(0,150)
		raw.bare_soil_ke = random.randf_range(0,1)
		raw.mulch_evaporation_factor = random.randf_range(0,1)
		raw.layers.clear()
		var water := []
		var depth := 0.0
		for index in random.randi_range(1,4):
			var thickness := random.randf_range(.01,.5)
			var wp := random.randf_range(0,.15)
			var fc := wp+random.randf_range(.03,.2)
			var sat := fc+random.randf_range(0,.2)
			raw.layers.append({"depth_m":thickness,"theta_wp":wp,"theta_fc":fc,"theta_sat":sat,"drainage_mm_day":random.randf_range(0,200)})
			water.append(random.randf()*raw.area_m2*thickness*1000*sat)
			depth += thickness
		var soil := reader.soil(raw)
		assert(soil!=null,reader.error)
		var weather: Dictionary = fixture.forcing.duplicate(true)
		weather.demands[0].root_depth_m = depth*random.randf_range(.05,1)
		weather.demands[0].area_fraction = random.randf_range(.05,1)
		weather.et0_mm_day = random.randf_range(0,20)
		weather.rain_mm_day = random.randf_range(0,500)
		weather.capillary_mm_day = random.randf_range(0,20)
		weather.frozen = i%7==0
		var forcing := reader.forcing(weather,soil)
		assert(forcing!=null,reader.error)
		var result := Balance.step(soil,water,forcing,random.randi_range(1,86400))
		conserved(water,result)
		assert(Balance.valid_water(soil,result.water_l))
		conserved(water,Balance.irrigate(soil,water,random.randf_range(0,1000),random.randf_range(.01,1),weather.frozen))

func verify_replay(soil: Inputs.Soil) -> void:
	var replay := Replay.new(true)
	var start := replay.create("fixture:shared-cell",fixture.parameters,fixture.water_l,0,[fixture.forcing])
	assert(not start.is_empty(),replay.error)
	var original := JSON.stringify(start)
	var offline := start.duplicate(true)
	offline.irrigations = [{"at_utc":5432,"gross_l":15,"efficiency":.8},{"at_utc":25000,"gross_l":5,"efficiency":1}]
	offline.last_irrigation_utc = 25000
	var result := replay.advance(offline,172800)
	assert(result.ok and result.complete)
	near(Replay.residual(result.state),0)
	var online := offline.duplicate(true)
	for at in range(1,172800,997):
		var partial := replay.advance(online,at)
		assert(partial.ok and partial.complete)
		online = partial.state
	var final := replay.advance(online,172800)
	near(final.state.water_l[0],result.state.water_l[0],"Online/offline")
	assert(final.state==result.state,"Inspection frequency changed the canonical result")
	var event1 := replay.irrigate(start,5432,15,.8)
	assert(event1.ok and event1.complete)
	var event2 := replay.irrigate(event1.state,25000,5,1)
	assert(event2.ok and event2.complete)
	assert(replay.advance(event2.state,172800).state==result.state,"Appending events online changed offline replay")
	assert(not replay.irrigate(event2.state,25000,5,1).ok,"Duplicate irrigation accepted")
	var repeated := replay.advance(result.state,172800)
	assert(repeated.state==result.state and repeated.steps==0)
	var rollback := replay.advance(result.state,100)
	assert(rollback.state==result.state and rollback.steps==0 and rollback.reason.contains("rollback"))
	var partial := replay.advance(start,1234)
	assert(partial.complete and partial.state.at_utc==0 and partial.projection.at_utc==1234)
	assert(partial.projection.water_l[0]<partial.state.water_l[0])
	# Missing history and catch-up budgets retain the last real checkpoint.
	var missing := start.duplicate(true)
	missing.history = []
	var no_weather := replay.advance(missing,10000)
	assert(no_weather.ok and not no_weather.complete and no_weather.state==missing)
	assert(not replay.irrigate(missing,10000,5,1).ok)
	var limited := replay.advance(start,172800,2)
	assert(limited.ok and not limited.complete and limited.steps==2 and limited.state.at_utc==7200)
	var resumed: Dictionary = limited.state
	var calls := 1
	while true:
		var next := replay.advance(resumed,172800,2)
		assert(next.ok)
		resumed = next.state
		calls += 1
		if next.complete: break
		assert(calls<30)
	assert(resumed==replay.advance(start,172800).state)
	var long_raw: Dictionary = fixture.forcing.duplicate(true)
	long_raw.end_utc = 10*365*86400
	var long_start := replay.create("fixture:ten-years",fixture.parameters,fixture.water_l,0,[long_raw])
	var long_result := replay.advance(long_start,long_raw.end_utc)
	assert(long_result.steps==Replay.MAX_STEPS and not long_result.complete)
	assert(long_result.state.at_utc==Replay.MAX_STEPS*3600)
	# Many independent diagnostic cells still have an explicit per-call step cap.
	var started := Time.get_ticks_msec()
	for i in 64:
		var many := replay.advance(start,86400)
		assert(many.ok and many.complete and many.steps==24)
	print("MEASURE 64 one-day shared-cell replays / 1536 integration steps: ",Time.get_ticks_msec()-started," ms (headless numerical kernel, not rendered performance)")
	# Explicit stage/weather/root input transitions become canonical boundaries.
	var early: Dictionary = fixture.forcing.duplicate(true)
	early.end_utc = 9999
	var late: Dictionary = fixture.forcing.duplicate(true)
	late.start_utc = 9999
	late.demands[0].kc = .1
	late.demands[0].stage = "fixture-later-stage"
	var staged := replay.create("fixture:stages",fixture.parameters,fixture.water_l,0,[early,late])
	assert(not staged.is_empty(),replay.error)
	var staged_offline := replay.advance(staged,172800)
	var stage_online := replay.advance(staged,8001)
	stage_online = replay.advance(stage_online.state,10001)
	stage_online = replay.advance(stage_online.state,172800)
	assert(staged_offline.state==stage_online.state)
	var night := early.duplicate(true)
	night.et0_mm_day = 0
	var daylight := replay.create("fixture:night-day",fixture.parameters,fixture.water_l,0,[night,late])
	assert(replay.advance(daylight,9999).state.water_l==fixture.water_l)
	assert(replay.advance(daylight,172800).state.water_l[0]<fixture.water_l[0])
	var gap := early.duplicate(true)
	gap.end_utc = 8000
	var with_gap := replay.create("fixture:gap",fixture.parameters,fixture.water_l,0,[gap,late])
	var paused := replay.advance(with_gap,172800)
	assert(not paused.complete and paused.state.at_utc==8000)
	var overlapping := late.duplicate(true)
	overlapping.start_utc = 9998
	assert(replay.create("fixture:overlap",fixture.parameters,fixture.water_l,0,[early,overlapping]).is_empty())
	var corrupt: Dictionary = result.state.duplicate(true)
	corrupt.water_l[0] += 1
	assert(not replay.validate(corrupt))
	assert(JSON.stringify(start)==original,"Replay mutated the source checkpoint")
