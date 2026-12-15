extends Node
## HTTPS-only optional regional model feed. Device-local choice/cache, no API key.
signal changed
signal locations_found(values: Array[Dictionary])
const Data := preload("res://features/weather/live_weather_data.gd")
const FORECAST_HOST := "api.open-meteo.com"
const GEOCODE_HOST := "geocoding-api.open-meteo.com"
const CACHE := "user://weather_cache_v1.json"
const SETTINGS := "user://title_settings.cfg"
const REFRESH_SECONDS := 900
var enabled := false
var location := {}
var payload := {}
var fetched_at := 0
var network_ok := false
var status := "Live weather is off."
var timer := 0.0
var request_serial := 0
var geo_serial := 0
var request_node: HTTPRequest
var geo_node: HTTPRequest
var autostart := true

func _ready() -> void:
	var config := ConfigFile.new()
	config.load(SETTINGS)
	var value: Variant = config.get_value("weather","location",{})
	if Data.location_valid(value): location = value
	enabled = bool(config.get_value("weather","live",false)) and not location.is_empty()
	load_cache()
	if enabled and autostart: refresh()

func _process(delta: float) -> void:
	if not enabled or not autostart: return
	timer += delta
	if timer>=REFRESH_SECONDS:
		timer = 0
		refresh()

func _http(host: String) -> HTTPRequest:
	var node := HTTPRequest.new()
	node.timeout = 12
	node.body_size_limit = 2000000
	node.max_redirects = 0
	node.use_threads = true
	add_child(node)
	# Honor configured HTTPS proxy and CA trust without changing either policy or TLS.
	var proxy := OS.get_environment("HTTPS_PROXY")
	if proxy.is_empty(): proxy = OS.get_environment("https_proxy")
	var bypass := OS.get_environment("NO_PROXY")+","+OS.get_environment("no_proxy")
	var skip := false
	for domain in bypass.split(","):
		if domain.strip_edges()==host or (domain.begins_with(".") and host.ends_with(domain)): skip = true
	if not skip and proxy.begins_with("http://"):
		var authority := proxy.trim_prefix("http://").get_slice("/",0)
		if not authority.contains("@") and authority.get_slice(":",1).is_valid_int():
			node.set_https_proxy(authority.get_slice(":",0),int(authority.get_slice(":",1)))
	var ca_path := OS.get_environment("SSL_CERT_FILE")
	if not ca_path.is_empty() and FileAccess.file_exists(ca_path):
		var certificate := X509Certificate.new()
		if certificate.load(ca_path)==OK: node.set_tls_options(TLSOptions.client(certificate))
	return node

func choose(value: Dictionary) -> bool:
	if not Data.location_valid(value): return false
	var config := ConfigFile.new()
	config.load(SETTINGS)
	config.set_value("weather","location",value.duplicate(true))
	config.set_value("weather","live",true)
	if config.save(SETTINGS)!=OK: return false
	location = value.duplicate(true)
	enabled = true
	payload = {}
	network_ok = false
	fetched_at = 0
	refresh()
	changed.emit()
	return true

func use_simulated() -> void:
	enabled = false
	request_serial += 1
	if is_instance_valid(request_node): request_node.cancel_request(); request_node.queue_free()
	var config := ConfigFile.new()
	config.load(SETTINGS)
	config.set_value("weather","live",false)
	config.save(SETTINGS)
	status = "Simulated neighborhood weather."
	changed.emit()

func resume() -> bool:
	if not Data.location_valid(location): return false
	var config := ConfigFile.new()
	config.load(SETTINGS)
	config.set_value("weather","live",true)
	if config.save(SETTINGS)!=OK: return false
	enabled = true
	refresh()
	changed.emit()
	return true

func refresh() -> void:
	if not enabled or not autostart or not Data.location_valid(location): return
	request_serial += 1
	var serial := request_serial
	if is_instance_valid(request_node): request_node.cancel_request(); request_node.queue_free()
	request_node = _http(FORECAST_HOST)
	var requested := location.duplicate(true)
	request_node.request_completed.connect(_received.bind(serial,requested))
	status = "Refreshing regional weather…"
	var url := "https://%s/v1/forecast?latitude=%s&longitude=%s&timezone=GMT&timeformat=unixtime&forecast_days=7&past_days=2&wind_speed_unit=kmh&precipitation_unit=mm" % [FORECAST_HOST,str(location.latitude),str(location.longitude)]
	url += "&current="+(",".join(Data.CURRENT_FIELDS)).uri_encode()
	url += "&hourly="+(",".join(Data.HOURLY_FIELDS)).uri_encode()
	url += "&daily="+(",".join(Data.DAILY_FIELDS)).uri_encode()
	if request_node.request(url)!=OK:
		network_ok = false
		status = "Live weather unavailable; using labelled cache or simulated fallback."
		changed.emit()

func _received(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray, serial: int, requested: Dictionary) -> void:
	if serial!=request_serial or not enabled or requested!=location: return
	var value: Variant = JSON.parse_string(body.get_string_from_utf8()) if result==HTTPRequest.RESULT_SUCCESS and code==200 else null
	if not Data.valid(value) or not Data.matches_location(value,requested):
		network_ok = false
		status = "Live weather unavailable or incomplete; using labelled cache or simulated fallback."
		changed.emit()
		return
	var now := int(Time.get_unix_time_from_system())
	var normalized := Data.current(value,now,now,false)
	if normalized.is_empty():
		network_ok = false
		status = "Weather response does not cover the current UTC date."
		changed.emit()
		return
	payload = value
	fetched_at = now
	network_ok = true
	status = ("Live regional model" if normalized.live_status=="live" else "Cached regional forecast")+" · Open-Meteo"
	save_cache()
	changed.emit()

func current(now: int) -> Dictionary:
	if not enabled or payload.is_empty(): return {}
	return Data.current(payload,now,fetched_at,not network_ok or now-fetched_at>2*REFRESH_SECONDS)

func load_cache() -> void:
	var file := FileAccess.open(CACHE,FileAccess.READ)
	if file==null or file.get_length()>2000000: return
	var value: Variant = JSON.parse_string(file.get_as_text())
	if not value is Dictionary or value.get("version")!=1 or value.get("location")!=location or not Data.numeric(value.get("fetched_at"),0,253402300799) or not Data.valid(value.get("payload")) or not Data.matches_location(value.payload,location): return
	payload = value.payload
	fetched_at = int(value.fetched_at)
	network_ok = false
	status = "Cached regional model · Open-Meteo"

func save_cache() -> void:
	var text := JSON.stringify({"version":1,"location":location,"fetched_at":fetched_at,"payload":payload})
	if text.to_utf8_buffer().size()>2000000: return
	var file := FileAccess.open(CACHE+".tmp",FileAccess.WRITE)
	if file==null: return
	file.store_string(text)
	file.flush()
	var error := file.get_error()
	file.close()
	if error==OK and FileAccess.get_file_as_string(CACHE+".tmp")==text:
		DirAccess.rename_absolute(ProjectSettings.globalize_path(CACHE+".tmp"),ProjectSettings.globalize_path(CACHE))

func search(city: String) -> void:
	if city.strip_edges().length()<2 or city.length()>128: return
	geo_serial += 1
	if is_instance_valid(geo_node): geo_node.cancel_request(); geo_node.queue_free()
	geo_node = _http(GEOCODE_HOST)
	geo_node.request_completed.connect(_geocoded.bind(geo_serial))
	status = "Looking up city…"
	changed.emit()
	var url := "https://%s/v1/search?name=%s&count=10&language=en&format=json" % [GEOCODE_HOST,city.strip_edges().uri_encode()]
	if geo_node.request(url)!=OK: _geocoded(HTTPRequest.RESULT_CANT_CONNECT,0,PackedStringArray(),PackedByteArray(),geo_serial)

func _geocoded(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray, serial: int) -> void:
	if serial!=geo_serial: return
	var values: Array[Dictionary] = []
	if result==HTTPRequest.RESULT_SUCCESS and code==200:
		values = Data.locations(JSON.parse_string(body.get_string_from_utf8()))
	status = "Choose a matching city." if not values.is_empty() else "City lookup unavailable or no matching city. Your previous choice was kept."
	locations_found.emit(values)
	changed.emit()
