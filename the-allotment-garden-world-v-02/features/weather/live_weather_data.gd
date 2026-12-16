extends RefCounted
## Open-Meteo regional MODEL data, not a station measurement or approved soil model.
const MAX_AGE := 6*3600
const CURRENT_FIELDS := ["temperature_2m","rain","wind_speed_10m","wind_direction_10m","wind_gusts_10m","cloud_cover","weather_code"]
const HOURLY_FIELDS := ["temperature_2m","rain","precipitation_probability","weather_code","cloud_cover","wind_speed_10m","wind_direction_10m","wind_gusts_10m"]
const DAILY_FIELDS := ["temperature_2m_max","temperature_2m_min","rain_sum","precipitation_probability_max","weather_code"]

static func numeric(value: Variant, low: float, high: float) -> bool:
	return (value is int or value is float) and is_finite(value) and value>=low and value<=high

static func location_valid(value: Variant) -> bool:
	return value is Dictionary and value.get("label") is String and not value.label.strip_edges().is_empty() and value.label.length()<=200 and numeric(value.get("latitude"),-90,90) and numeric(value.get("longitude"),-180,180)

static func condition(code: int) -> Dictionary:
	if code==0: return {"condition":"Sunny","condition_index":0}
	if code in [1,2]: return {"condition":"Partly cloudy","condition_index":1}
	if code in [45,48]: return {"condition":"Fog","condition_index":2}
	if code in [51,53,55,56,57,80,81,82]: return {"condition":"Showers / drizzle","condition_index":3}
	if code in [61,63,65,66,67]: return {"condition":"Rainy","condition_index":4}
	if code in [71,73,75,77,85,86]: return {"condition":"Snow","condition_index":2}
	if code in [95,96,99]: return {"condition":"Thunderstorms","condition_index":4}
	return {"condition":"Cloudy","condition_index":2}

static func valid(payload: Variant) -> bool:
	if not payload is Dictionary or payload.get("utc_offset_seconds")!=0: return false
	if not numeric(payload.get("latitude"),-90,90) or not numeric(payload.get("longitude"),-180,180): return false
	for key in ["current","current_units","hourly","hourly_units","daily","daily_units"]:
		if not payload.get(key) is Dictionary: return false
	for pair in [["temperature_2m","°C"],["rain","mm"],["wind_speed_10m","km/h"],["wind_direction_10m","°"],["wind_gusts_10m","km/h"]]:
		if payload.current_units.get(pair[0])!=pair[1] or payload.hourly_units.get(pair[0])!=pair[1]: return false
	if payload.daily_units.get("rain_sum")!="mm" or payload.daily_units.get("temperature_2m_max")!="°C" or payload.daily_units.get("temperature_2m_min")!="°C": return false
	if not numeric(payload.current.get("time"),0,253402300799) or not numeric(payload.current.get("interval"),1,3600): return false
	for key in CURRENT_FIELDS:
		if key in ["cloud_cover","wind_gusts_10m"] and payload.current.get(key)==null: continue
		if not field_valid(key,payload.current.get(key)): return false
	for group in [["hourly",HOURLY_FIELDS,600],["daily",DAILY_FIELDS,16]]:
		var data: Dictionary = payload[group[0]]
		if not data.get("time") is Array or data.time.is_empty() or data.time.size()>group[2]: return false
		var previous := -1.0
		for time in data.time:
			if not numeric(time,0,253402300799) or time<=previous: return false
			previous = time
		for key in group[1]:
			if not data.get(key) is Array or data[key].size()!=data.time.size(): return false
			for value in data[key]:
				if value==null: continue
				if not field_valid(key,value): return false
	return true

static func matches_location(payload: Dictionary, location: Dictionary) -> bool:
	return location_valid(location) and absf(payload.latitude-location.latitude)<2 and absf(fposmod(payload.longitude-location.longitude+180,360)-180)<2

static func field_valid(key: String, value: Variant) -> bool:
	if key.begins_with("temperature"): return numeric(value,-100,70)
	if key in ["rain","rain_sum"]: return numeric(value,0,3000)
	if key.begins_with("wind_direction"): return numeric(value,0,360)
	if key.begins_with("wind_"): return numeric(value,0,400)
	if key.begins_with("precipitation_probability") or key=="cloud_cover": return numeric(value,0,100)
	if key=="weather_code": return numeric(value,0,99) and value==floor(value) and int(value) in [0,1,2,3,45,48,51,53,55,56,57,61,63,65,66,67,71,73,75,77,80,81,82,85,86,95,96,99]
	return false

static func date_fields(time: int) -> Dictionary:
	var date := Time.get_datetime_dict_from_unix_time(time)
	return {"day":floori(time/86400.0),"date":"%04d-%02d-%02d" % [date.year,date.month,date.day],"weekday":["Sun","Mon","Tue","Wed","Thu","Fri","Sat"][date.weekday]}

static func day(payload: Dictionary, time: int) -> Dictionary:
	var target := floori(time/86400.0)
	for i in payload.daily.time.size():
		if floori(payload.daily.time[i]/86400.0)!=target: continue
		var result := date_fields(time)
		result.merge(condition(int(payload.daily.weather_code[i])) if payload.daily.weather_code[i]!=null else {"condition":"Unavailable","condition_index":2})
		result.merge({"high_c":payload.daily.temperature_2m_max[i],"low_c":payload.daily.temperature_2m_min[i],"rainfall_mm":payload.daily.rain_sum[i],"rain_chance":payload.daily.precipitation_probability_max[i],"source":"open_meteo_model","weather_model":"open-meteo-v1","wind_kmh":null})
		return result
	return {}

static func current(payload: Dictionary, now: int, fetched_at: int, cached: bool) -> Dictionary:
	if not valid(payload) or fetched_at>now+300 or now-fetched_at>MAX_AGE: return {}
	var result := day(payload,now)
	if result.is_empty(): return {}
	var data: Dictionary = payload.current
	var interval: float = data.interval
	# Older cached 'current' values are not silently treated as today's observation.
	# Use a covered hourly forecast and label the result cached/modelled.
	if absf(now-float(data.time))>3600:
		var index := -1
		for i in payload.hourly.time.size():
			if int(payload.hourly.time[i])<=now and now<int(payload.hourly.time[i])+3600: index = i
		if index<0: return {}
		data = {"time":payload.hourly.time[index]}
		for key in HOURLY_FIELDS: data[key] = payload.hourly[key][index]
		for key in ["temperature_2m","rain","wind_speed_10m","wind_direction_10m","weather_code"]:
			if not field_valid(key,data[key]): return {}
		interval = 3600
		cached = true
	result.merge(condition(int(data.weather_code)),true)
	result.merge({"temperature_c":data.temperature_2m,"rain_rate_mm_h":data.rain*3600.0/interval,
		"wind_kmh":data.wind_speed_10m,"wind_gust_kmh":data.wind_gusts_10m,"wind_direction_degrees":data.wind_direction_10m,
		"cloud_cover":data.cloud_cover,"clock_label":Time.get_time_string_from_unix_time(now)+" UTC","weather_time":int(data.time),
		"fetched_at":fetched_at,"live_status":"cached" if cached else "live","et0_mm_day":null,
		"grid_latitude":payload.latitude,"grid_longitude":payload.longitude,"sampling":"regional_model"},true)
	return result

static func rainfall_between(payload: Dictionary, start_utc: int, end_utc: int, budget: int, fetched_at: int) -> Dictionary:
	if start_utc<0 or end_utc<start_utc or budget<1 or budget>4096: return {"ok":false,"reason":"Invalid rainfall interval/budget."}
	var cursor := start_utc
	var records := []
	var total := 0.0
	# Open-Meteo hourly rain is a preceding-hour sum, not an instantaneous rate.
	for i in payload.hourly.time.size():
		var end := int(payload.hourly.time[i])
		if cursor<end-3600: break
		if cursor>=end: continue
		if records.size()>=budget or cursor>=end_utc: break
		if payload.hourly.rain[i]==null: break
		var boundary := mini(end,end_utc)
		var amount: float = payload.hourly.rain[i]*(boundary-cursor)/3600.0
		records.append({"start_utc":cursor,"end_utc":boundary,"rainfall_mm":amount,"rain_rate_mm_h":payload.hourly.rain[i],"source":"open_meteo_model","weather_model":"open-meteo-v1","kind":"forecast" if end>fetched_at else "modelled_history","fetched_at":fetched_at,"grid_latitude":payload.latitude,"grid_longitude":payload.longitude})
		total += amount
		cursor = boundary
	return {"ok":true,"rainfall_mm":total,"records":records,"through_utc":cursor,"complete":cursor==end_utc,"source":"open_meteo_model","et0_mm_day":null,"interval_semantics":"preceding_hour"}

static func forecast(payload: Dictionary, now: int, count: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for offset in range(1,count+1):
		var value := day(payload,now+offset*86400)
		if value.is_empty(): break
		result.append(value)
	return result

static func locations(payload: Variant) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if not payload is Dictionary or not payload.get("results",[]) is Array: return result
	for entry in payload.get("results",[]):
		if not entry is Dictionary or not entry.get("name") is String: continue
		var label: String = entry.name+", "+str(entry.get("admin1",""))+", "+str(entry.get("country_code",""))
		var value := {"label":label,"latitude":entry.get("latitude"),"longitude":entry.get("longitude")}
		if location_valid(value): result.append(value)
		if result.size()==10: break
	return result
