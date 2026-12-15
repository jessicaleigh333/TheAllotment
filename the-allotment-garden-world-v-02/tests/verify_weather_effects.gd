extends SceneTree
const Weather := preload("res://features/weather/weather_system.gd")
const Effects := preload("res://features/weather/weather_effects.gd")
const Builder := preload("res://assets/garden_art/mesh_builder.gd")
const Store := preload("res://features/market/market_store.gd")

func _initialize() -> void:
	call_deferred("verify")

func verify() -> void:
	verify_seasonal_trends()
	var provider := Weather.new()
	var day := 20500
	var wet_day := -1
	for offset in 200:
		var weather := provider.daily_weather(day+offset)
		var rain := provider.rainfall_between((day+offset)*86400,(day+offset+1)*86400)
		assert(rain.ok and rain.complete and rain.records.size()==24)
		assert(absf(rain.rainfall_mm-weather.rainfall_mm)<.00000001)
		assert(rain.et0_mm_day==null and rain.calibration=="artistic_unvalidated")
		assert(rain==provider.rainfall_between((day+offset)*86400,(day+offset+1)*86400))
		if weather.condition_index not in [3,4]: assert(weather.rainfall_mm==0)
		if weather.rainfall_mm>0: wet_day = day+offset
	assert(wet_day>=0)
	var start := wet_day*86400+777
	var end := start+70000
	var whole := provider.rainfall_between(start,end)
	var a := provider.rainfall_between(start,start+4321)
	var b := provider.rainfall_between(start+4321,end)
	assert(absf(whole.rainfall_mm-a.rainfall_mm-b.rainfall_mm)<.00000001)
	var limited := provider.rainfall_between(start,end,2)
	assert(not limited.complete and limited.records.size()==2)
	var resumed := provider.rainfall_between(limited.through_utc,end)
	assert(absf(whole.rainfall_mm-limited.rainfall_mm-resumed.rainfall_mm)<.00000001)
	assert(not provider.rainfall_between(end,start).ok)
	assert(not provider.rainfall_between(0,end,0).ok)
	assert(provider.weather_at(start).source=="simulated_neighborhood")
	provider.free()
	assert(not Effects.valid_sample({"rain_rate_mm_h":NAN,"wind_kmh":4,"wind_direction_degrees":5}))
	var world = load("res://main.tscn").instantiate()
	root.add_child(world)
	await process_frame
	await physics_frame
	var effects = world.weather_effects
	var weather = world.get_node("GardenWeather")
	weather.set_simulation_time(int(Time.get_unix_time_from_datetime_string("2026-10-13T12:00:00")))
	var initial: Dictionary = weather.current_weather().duplicate(true)
	var records := JSON.stringify(Store.new().data)
	var original_phase: bool = world.garden_lighting.manual_override
	effects.set_preview("Clear")
	assert(not effects.drops.visible)
	var sun_energy: float = world.garden_lighting.suns[0].node.light_energy
	assert(effects.preview_badge.visible)
	effects.set_preview("Rain & wind")
	assert(effects.drops.visible and effects.splashes.visible)
	assert(effects.rain_rate==4.5 and effects.wind_velocity.length()>9)
	assert(effects.audio.rain.playing and effects.audio.wind.playing)
	assert(world.garden_lighting.suns[0].node.light_energy<sun_energy)
	assert(world.garden_lighting.manual_override==original_phase)
	assert(Builder.material(1).get_shader_parameter("weather_wind").length()>0)
	for i in 5: await process_frame
	assert(effects.drops.multimesh.visible_instance_count==Effects.MAX_DROPS)
	assert(effects.ray_count<=Effects.RAY_BUDGET)
	# Dummy headless rendering does not retain GPU MultiMesh transforms. Inspect
	# the actual CPU positions sent to it; capture_weather verifies real rendering.
	var before: Vector3 = effects.rain_positions[0]
	await create_timer(.12).timeout
	assert(effects.rain_positions[0]!=before,"Rain does not move")
	assert(effects.shelters.size()>0)
	for shelter in effects.shelters:
		var id: String = shelter.get_meta("garden_asset","")
		if id not in ["shed","greenhouse","stall"]: continue
		var height: float = effects.surface_height(shelter.global_position,false)
		assert(height>shelter.global_position.y+2,"Rain passes through a roof")
		assert(effects.sheltered(shelter.global_position+Vector3.UP))
	# Existing sound/reduced-motion choices remain effective while weather amounts
	# and the UTC clock keep their original values.
	var config := ConfigFile.new()
	config.set_value("title","muted",true)
	config.set_value("title","reduced_motion",true)
	assert(config.save("user://title_settings.cfg")==OK)
	effects.refresh_preferences()
	assert(not effects.drops.visible and not effects.splashes.visible)
	assert(not effects.audio.rain.playing and not effects.audio.wind.playing)
	assert(Builder.material(1).get_shader_parameter("motion")==0.0)
	config.set_value("title","muted",false)
	config.set_value("title","reduced_motion",false)
	config.set_value("weather","visuals",false)
	assert(config.save("user://title_settings.cfg")==OK)
	effects.refresh_preferences()
	assert(not effects.drops.visible and effects.audio.rain.playing)
	assert(Builder.material(1).get_shader_parameter("weather_wind")==Vector2.ZERO)
	config.set_value("weather","sounds",false)
	assert(config.save("user://title_settings.cfg")==OK)
	effects.refresh_preferences()
	assert(not effects.audio.rain.playing)
	assert(weather.current_weather()==initial)
	assert(JSON.stringify(Store.new().data)==records)
	effects.set_preview("")
	assert(not effects.preview_badge.visible and effects.preview.is_empty())
	var hud = world.get_node("GameHUD")
	hud.weather_button.pressed.emit()
	var panel = hud.content.get_child(0)
	assert(panel.current_details.text.contains("mm/h"))
	assert(panel.find_child("WeatherPreview",true,false)!=null)
	assert(panel.has_node("WeatherScroll"))
	hud._close()
	world.free()
	print("PASS weather: deterministic simulated rain rates/amounts, partial/bounded history, moving capped rain, authored roof shelter, wind/overcast/audio, preferences and unchanged clock/growth/save state")
	quit()


func verify_seasonal_trends() -> void:
	var climate = Weather.SeasonalRain
	var totals: Array[float] = []
	var wet: Array[int] = []
	totals.resize(12)
	totals.fill(0.0)
	wet.resize(12)
	wet.fill(0)
	var first := int(Time.get_unix_time_from_datetime_string("1991-01-01T00:00:00"))/86400
	var end := int(Time.get_unix_time_from_datetime_string("2031-01-01T00:00:00"))/86400
	for day in range(first,end):
		var month := int(Time.get_datetime_dict_from_unix_time(day*86400).month)-1
		var hours: Array[float] = climate.hours(day,20261013)
		assert(hours.size()==24)
		var amount := 0.0
		for rate in hours:
			assert(is_finite(rate) and rate>=0 and rate<50)
			amount += rate
		totals[month] += amount
		if amount>0: wet[month] += 1
	for month in 12:
		assert(absf(totals[month]/40-climate.MONTHLY_MM[month])<climate.MONTHLY_MM[month]*.25)
		assert(absf(wet[month]/40.0-climate.WET_DAYS[month])<climate.WET_DAYS[month]*.25)
	var leap := int(Time.get_unix_time_from_datetime_string("2028-02-29T00:00:00"))/86400
	assert(climate.hours(leap,123)==climate.hours(leap,123))
	assert(climate.hours(leap,123)!=climate.hours(leap+1,123) or climate.hours(leap+1,123)!=climate.hours(leap+2,123))
