extends RefCounted
## Approximate humid-temperate seasonal tuning, NOT imported historical records.
## Monthly rainfall/wet-day targets are estimates; later replace with sourced normals.
const VERSION := "seasonal-rain-estimate-v1"
const MONTHLY_MM := [95.0,90.0,110.0,100.0,110.0,110.0,120.0,115.0,105.0,90.0,85.0,100.0]
const WET_DAYS := [9.0,9.0,10.0,9.0,10.0,11.0,11.0,10.0,8.0,7.0,8.0,9.0]

static func hours(day: int, neighborhood_seed: int) -> Array[float]:
	var date := Time.get_datetime_dict_from_unix_time(day*86400)
	var month := int(date.month)
	var next_month := month+1 if month<12 else 1
	var next_year := int(date.year)+(1 if month==12 else 0)
	var first := Time.get_unix_time_from_datetime_string("%04d-%02d-01T00:00:00" % [date.year,month])
	var next := Time.get_unix_time_from_datetime_string("%04d-%02d-01T00:00:00" % [next_year,next_month])
	var days_in_month := (next-first)/86400.0
	var random := RandomNumberGenerator.new()
	random.seed = hash("%s:%d:%d" % [VERSION,neighborhood_seed,day])
	var result: Array[float] = []
	result.resize(24)
	result.fill(0.0)
	if random.randf()>=WET_DAYS[month-1]/days_in_month: return result
	var total: float = MONTHLY_MM[month-1]/WET_DAYS[month-1]*random.randf_range(.35,1.65)
	var start := random.randi_range(0,23)
	var duration := random.randi_range(3,10)
	var weights: Array[float] = []
	var weight_sum := 0.0
	for hour in duration:
		var weight := random.randf_range(.25,1.0)
		weights.append(weight)
		weight_sum += weight
	for hour in duration: result[(start+hour)%24] = total*weights[hour]/weight_sum
	return result
