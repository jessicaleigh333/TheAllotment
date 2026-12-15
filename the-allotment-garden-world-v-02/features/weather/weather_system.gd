extends Node
## Deterministic neighborhood weather, shared by today and the rolling forecast.
signal weather_changed
@export var neighborhood_seed := 20261013
@export var neighborhood_name := "French garden neighborhood"
@export var use_system_clock := true
var simulation_time := 0
var last_hour := -1
const CONDITIONS := ["Sunny", "Partly cloudy", "Cloudy", "Light showers", "Rainy", "Breezy"]
const Live := preload("res://features/weather/live_weather_client.gd")
const SeasonalRain := preload("res://features/weather/seasonal_rain.gd")
var live: Node

func _ready() -> void:
	live = Live.new()
	live.name = "LiveRegionalWeather"
	live.autostart = use_system_clock
	add_child(live)
	live.changed.connect(func(): weather_changed.emit())
	_tick()

func _process(_delta: float) -> void:
	_tick()

func timestamp() -> int:
	return int(Time.get_unix_time_from_system()) if use_system_clock else simulation_time

func _tick() -> void:
	var hour := floori(timestamp() / 3600.0)
	if hour != last_hour:
		last_hour = hour
		weather_changed.emit()

func set_simulation_time(value: int) -> void:
	use_system_clock = false
	if live!=null: live.autostart = false
	simulation_time = maxi(0, value)
	_tick()

func daily_weather(day: int) -> Dictionary:
	var random := RandomNumberGenerator.new()
	random.seed = hash("allotment-weather-v1:%d:%d" % [neighborhood_seed, day])
	var date := Time.get_datetime_dict_from_unix_time(day * 86400)
	var month := int(date.month)
	# Temperate seasonal baseline. Temperatures are stored in Celsius.
	var seasonal := 13.0 + 9.0 * cos((float(month) - 7.0) * TAU / 12.0)
	var condition_index := random.randi_range(0, CONDITIONS.size() - 1)
	var high := snappedf(seasonal + random.randf_range(-3.0, 4.0), 0.1)
	var low := snappedf(high - random.randf_range(5.0, 9.0), 0.1)
	var rain_chance: int = [5, 15, 30, 65, 90, 20][condition_index] + random.randi_range(-4, 4)
	var wind := random.randi_range(5, 15) if condition_index != 5 else random.randi_range(18, 29)
	# Separate stream preserves v1 temperature/wind draws; rain now follows a
	# monthly estimated climate profile rather than uniform rainy-day categories.
	var rain := rain_hours(day,condition_index)
	var total := 0.0
	for amount in rain: total += amount
	# Owner-authorized approximate seasonal wet days replace uniform daily rain.
	if total>0: condition_index = 4 if total>=12 else 3
	elif condition_index in [3,4]: condition_index = 2
	rain_chance = 85 if total>0 else 10
	var direction := RandomNumberGenerator.new()
	direction.seed = hash("allotment-weather-wind-v1:%d:%d" % [neighborhood_seed,day])
	return {"day": day, "date": "%04d-%02d-%02d" % [date.year,date.month,date.day], "weekday": ["Sun","Mon","Tue","Wed","Thu","Fri","Sat"][date.weekday], "condition": CONDITIONS[condition_index], "condition_index": condition_index, "high_c": high, "low_c": low, "rain_chance": clampi(rain_chance,0,100), "wind_kmh": wind,
		"rainfall_mm":total,"wind_direction_degrees":direction.randf_range(0,360),"source":"simulated_neighborhood","weather_model":"allotment-weather-v1+"+SeasonalRain.VERSION,"calibration":"seasonal_estimate_unvalidated"}

func rain_hours(day: int, _condition: int = 0) -> Array[float]:
	return SeasonalRain.hours(day,neighborhood_seed)

func current_weather() -> Dictionary:
	if use_system_clock and live!=null:
		var value: Dictionary = live.current(timestamp())
		if not value.is_empty(): return value
	return weather_at(timestamp())

func source_description() -> String:
	if use_system_clock and live!=null and live.enabled:
		var value: Dictionary = live.current(timestamp())
		if not value.is_empty(): return ("Live regional model" if value.live_status=="live" else "Cached regional forecast")+" · Open-Meteo · fetched "+Time.get_datetime_string_from_unix_time(value.fetched_at)+" UTC · weather time "+Time.get_datetime_string_from_unix_time(value.weather_time)+" UTC"
		return "Live weather unavailable · simulated offline fallback. "+live.status
	return "Simulated seasonal weather · approximate rainfall trends, not measured history · no live connection."

func source_badge() -> String:
	if use_system_clock and live!=null:
		var value: Dictionary = live.current(timestamp())
		if not value.is_empty(): return ("Live regional model" if value.live_status=="live" else "Cached regional forecast")+" · Open-Meteo"
	return "Offline · approximate seasonal weather"

func weather_at(now: int) -> Dictionary:
	var day := floori(now / 86400.0)
	var result := daily_weather(day)
	var hour := fposmod(now / 3600.0,24.0)
	# Daily maximum at 15:00 and minimum at 03:00 (UTC garden clock).
	var warmth := (1.0 + cos((hour - 15.0) * TAU / 24.0)) * 0.5
	result.temperature_c = snappedf(lerpf(result.low_c, result.high_c, warmth),0.1)
	result.clock_label = "%02d:%02d UTC" % [floori(hour),floori(fposmod(now / 60.0,60.0))]
	result.rain_rate_mm_h = rain_hours(day,result.condition_index)[floori(hour)]
	result.wind_gust_kmh = result.wind_kmh*(1.2+.2*sin(hour*.63+day))
	return result

func rainfall_between(start_utc: int, end_utc: int, maximum_hours: int = 256) -> Dictionary:
	if use_system_clock and live!=null and live.enabled:
		if live.payload.is_empty(): return {"ok":false,"reason":"Live rainfall history unavailable; no simulated data substituted."}
		var result := Live.Data.rainfall_between(live.payload,start_utc,end_utc,maximum_hours,live.fetched_at)
		result.requested_location = live.location.duplicate(true)
		return result
	# Quantified *simulated* history for a future reviewed soil adapter. Bounded
	# continuation never replaces an old interval with today's conditions.
	if start_utc<0 or end_utc<start_utc or maximum_hours<1 or maximum_hours>4096:
		return {"ok":false,"reason":"Invalid rainfall interval/budget."}
	var cursor := start_utc
	var records := []
	var total := 0.0
	while cursor<end_utc and records.size()<maximum_hours:
		var boundary := mini((floori(cursor/3600.0)+1)*3600,end_utc)
		var weather := weather_at(cursor)
		var amount: float = weather.rain_rate_mm_h*(boundary-cursor)/3600.0
		records.append({"start_utc":cursor,"end_utc":boundary,"rainfall_mm":amount,"rain_rate_mm_h":weather.rain_rate_mm_h,"source":weather.source,"weather_model":weather.weather_model})
		total += amount
		cursor = boundary
	return {"ok":true,"rainfall_mm":total,"records":records,"through_utc":cursor,"complete":cursor==end_utc,"source":"simulated_neighborhood","calibration":"artistic_unvalidated","et0_mm_day":null}

func forecast(days: int = 5) -> Array[Dictionary]:
	if use_system_clock and live!=null and not live.current(timestamp()).is_empty():
		return Live.Data.forecast(live.payload,timestamp(),clampi(days,1,14))
	var result: Array[Dictionary] = []
	var today := floori(timestamp() / 86400.0)
	for offset in range(1, clampi(days,1,14) + 1): result.append(daily_weather(today + offset))
	return result

static func temperature(celsius: float, fahrenheit: bool = true) -> String:
	return "%d°%s" % [roundi(celsius * 9.0 / 5.0 + 32.0 if fahrenheit else celsius), "F" if fahrenheit else "C"]
