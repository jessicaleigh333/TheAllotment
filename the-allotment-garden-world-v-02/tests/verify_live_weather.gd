extends SceneTree
## Fixture-based protocol/cache tests. Never claim these are live network results.
const Data := preload("res://features/weather/live_weather_data.gd")
const Client := preload("res://features/weather/live_weather_client.gd")
const Weather := preload("res://features/weather/weather_system.gd")

func _initialize() -> void:
	call_deferred("verify")

func fixture(now: int) -> Dictionary:
	var midnight := floori(now/86400.0)*86400
	var current := {"time":now-60,"interval":900,"temperature_2m":10.0,"rain":.1,"wind_speed_10m":18.0,"wind_direction_10m":90,"wind_gusts_10m":25,"cloud_cover":90,"weather_code":63}
	var units := {"temperature_2m":"°C","rain":"mm","wind_speed_10m":"km/h","wind_direction_10m":"°","wind_gusts_10m":"km/h","cloud_cover":"%","weather_code":"wmo code","precipitation_probability":"%"}
	var hourly := {"time":[]}
	for key in Data.HOURLY_FIELDS: hourly[key] = []
	for i in range(-48,169):
		hourly.time.append(midnight+i*3600)
		for key in Data.HOURLY_FIELDS: hourly[key].append({"temperature_2m":10.0,"rain":.3,"precipitation_probability":70,"weather_code":63,"cloud_cover":90,"wind_speed_10m":18.0,"wind_direction_10m":90,"wind_gusts_10m":25}[key])
	var daily := {"time":[]}
	for key in Data.DAILY_FIELDS: daily[key] = []
	for i in range(-2,7):
		daily.time.append(midnight+i*86400)
		for key in Data.DAILY_FIELDS: daily[key].append({"temperature_2m_max":15,"temperature_2m_min":5,"rain_sum":7.2,"precipitation_probability_max":70,"weather_code":63}[key])
	return {"latitude":1.0,"longitude":2.0,"utc_offset_seconds":0,"current":current,"current_units":units,"hourly":hourly,"hourly_units":units.duplicate(),"daily":daily,"daily_units":{"rain_sum":"mm","temperature_2m_max":"°C","temperature_2m_min":"°C","precipitation_probability_max":"%","weather_code":"wmo code"}}

func verify() -> void:
	var now := int(Time.get_unix_time_from_system())
	var value := fixture(now)
	assert(Data.valid(value))
	var view := Data.current(value,now,now,false)
	assert(view.live_status=="live" and view.condition=="Rainy")
	assert(is_equal_approx(view.rain_rate_mm_h,.4))
	assert(view.wind_kmh==18 and view.et0_mm_day==null)
	assert(Data.forecast(value,now,5).size()==5)
	var cached := Data.current(value,now,now,true)
	assert(cached.live_status=="cached")
	assert(Data.current(value,now+Data.MAX_AGE+1,now,true).is_empty())
	assert(Data.current(value,now,now+301,false).is_empty())
	var forecast_cache := Data.current(value,now+7200,now,true)
	assert(forecast_cache.live_status=="cached" and is_equal_approx(forecast_cache.rain_rate_mm_h,.3))
	var start := floori(now/3600.0)*3600+777
	var rainfall := Data.rainfall_between(value,start,start+10000,256,now)
	assert(rainfall.complete and is_equal_approx(rainfall.rainfall_mm,.3*10000/3600.0))
	var limited := Data.rainfall_between(value,start,start+10000,1,now)
	assert(not limited.complete and limited.records.size()==1)
	var rest := Data.rainfall_between(value,limited.through_utc,start+10000,256,now)
	assert(is_equal_approx(rainfall.rainfall_mm,limited.rainfall_mm+rest.rainfall_mm))
	assert(rainfall.interval_semantics=="preceding_hour")
	var missing := Data.rainfall_between(value,start-20*86400,start,256,now)
	assert(not missing.complete and missing.records.is_empty())
	for key in Data.CURRENT_FIELDS:
		var bad := value.duplicate(true)
		bad.current[key] = null
		assert(Data.valid(bad) if key in ["cloud_cover","wind_gusts_10m"] else not Data.valid(bad))
	var partial := value.duplicate(true)
	partial.current.wind_gusts_10m = null
	partial.current.cloud_cover = null
	partial.daily.precipitation_probability_max.fill(null)
	partial.hourly.precipitation_probability.fill(null)
	assert(Data.valid(partial))
	assert(Data.current(partial,now,now,false).wind_gust_kmh==null)
	var gap := value.duplicate(true)
	gap.hourly.rain.fill(null)
	assert(Data.valid(gap))
	assert(not Data.rainfall_between(gap,start,start+3600,256,now).complete)
	var bad_units := value.duplicate(true)
	bad_units.current_units.wind_speed_10m = "m/s"
	assert(not Data.valid(bad_units))
	var bad_length := value.duplicate(true)
	bad_length.hourly.rain.pop_back()
	assert(not Data.valid(bad_length))
	assert(not Data.location_valid({"label":"Fixture","latitude":NAN,"longitude":0}))
	assert(not Data.matches_location(value,{"label":"Different grid","latitude":50,"longitude":20}))
	assert(Data.locations({"results":[{"name":"Fixture town","admin1":"Fixture state","country_code":"XX","latitude":1,"longitude":2}]}).size()==1)
	var client := Client.new()
	client.autostart = false
	root.add_child(client)
	var location := {"label":"Fixture region","latitude":1.0,"longitude":2.0}
	assert(client.choose(location))
	client.request_serial = 5
	client._received(HTTPRequest.RESULT_SUCCESS,200,PackedStringArray(),JSON.stringify(value).to_utf8_buffer(),5,location)
	assert(client.network_ok and client.current(now).live_status=="live")
	assert(FileAccess.file_exists(Client.CACHE))
	var bytes := FileAccess.get_file_as_bytes(Client.CACHE)
	client._received(HTTPRequest.RESULT_SUCCESS,200,PackedStringArray(),"{broken".to_utf8_buffer(),5,location)
	assert(not client.network_ok and client.current(now).live_status=="cached")
	assert(FileAccess.get_file_as_bytes(Client.CACHE)==bytes)
	client._received(HTTPRequest.RESULT_SUCCESS,200,PackedStringArray(),JSON.stringify(value).to_utf8_buffer(),4,location)
	assert(not client.network_ok,"A stale request overwrote current status")
	var reader := Client.new()
	reader.autostart = false
	root.add_child(reader)
	assert(reader.enabled and reader.location==location)
	assert(not reader.network_ok and reader.current(now).live_status=="cached")
	var weather := Weather.new()
	weather.use_system_clock = false
	root.add_child(weather)
	weather.use_system_clock = true
	weather.live.payload = value
	weather.live.fetched_at = now
	weather.live.enabled = true
	weather.live.network_ok = true
	assert(weather.current_weather().source=="open_meteo_model")
	assert(weather.source_badge().begins_with("Live regional model"))
	weather.live.fetched_at = now-Data.MAX_AGE-1
	assert(weather.current_weather().source=="simulated_neighborhood")
	assert(weather.source_description().contains("simulated offline fallback"))
	weather.live.payload = {}
	assert(not weather.rainfall_between(start,start+3600).ok,"Missing live history was replaced with simulated data")
	reader.use_simulated()
	assert(not reader.enabled)
	assert(reader.resume() and reader.enabled and reader.location==location)
	reader.use_simulated()
	# Changing the existing title settings must preserve the new weather section.
	var title = load("res://features/title/title_screen.tscn").instantiate()
	root.add_child(title)
	title._apply_settings()
	var saved := ConfigFile.new()
	assert(saved.load(Client.SETTINGS)==OK)
	assert(saved.get_value("weather","location")==location)
	title.free()
	weather.free()
	reader.free()
	client.free()
	print("PASS fixture-based live weather: strict units/unknowns, current and cached/expired states, UTC forecast, preceding-hour rain, bounded gaps, location persistence, atomic cache, stale request guards and explicit offline fallback; no live network claim")
	quit()
