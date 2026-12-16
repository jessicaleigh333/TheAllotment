extends VBoxContainer
## Forecast module; can also run independently with its own simulated provider.
var provider
var fahrenheit := true
var current_title: Label
var current_details: Label
var forecast_rows: VBoxContainer
var unit_button: Button
var place_title: Label
var source_note: Label
var locations: Array[Dictionary] = []
var location_choices: OptionButton
var connection_status: Label
var live_mode: CheckButton
var refresh_live: Button

func _ready() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	if provider == null:
		provider = preload("res://features/weather/weather_system.gd").new()
		add_child(provider)
	_build()
	_wrap_scroll()
	provider.weather_changed.connect(refresh)
	refresh()

func configure(weather_provider) -> void:
	provider = weather_provider

func _wrap_scroll() -> void:
	var controls := get_children()
	var scroll := ScrollContainer.new()
	scroll.name = "WeatherScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size.y = 340
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(scroll)
	var body := VBoxContainer.new()
	body.name = "WeatherBody"
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation",10)
	scroll.add_child(body)
	for child in controls:
		if child is Control: child.reparent(body)

func _label(text: String, size: int = 16, color: Color = Color("334632")) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size",size)
	label.add_theme_color_override("font_color",color)
	return label

func _number(value: Variant, format: String) -> String:
	return format % value if (value is float or value is int) and is_finite(value) else "—"

func _temperature(value: Variant) -> String:
	return provider.temperature(value,fahrenheit) if value is float or value is int else "—"

func _icon() -> AtlasTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = preload("res://ui/icons/storybook_icons.png")
	var cell := Vector2(atlas.atlas.get_width()/4.0,atlas.atlas.get_height()/3.0)
	atlas.region = Rect2(Vector2(2,1)*cell,cell)
	atlas.filter_clip = true
	return atlas

func _build() -> void:
	add_theme_constant_override("separation",12)
	var heading := HBoxContainer.new()
	add_child(heading)
	place_title = _label(provider.neighborhood_name,16)
	place_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(place_title)
	unit_button = Button.new()
	unit_button.text = "Show °C"
	unit_button.pressed.connect(func() -> void:
		fahrenheit = not fahrenheit
		unit_button.text = "Show °C" if fahrenheit else "Show °F"
		refresh()
	)
	heading.add_child(unit_button)
	source_note = _label("",13,Color("6e775e"))
	source_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(source_note)
	var today := HBoxContainer.new()
	today.add_theme_constant_override("separation",14)
	add_child(today)
	var icon := TextureRect.new()
	icon.texture = _icon()
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(84,84)
	today.add_child(icon)
	var details := VBoxContainer.new()
	today.add_child(details)
	current_title = _label("",25)
	details.add_child(current_title)
	current_details = _label("",15)
	details.add_child(current_details)
	add_child(HSeparator.new())
	add_child(_label("THE NEXT FIVE DAYS",14,Color("7b613a")))
	forecast_rows = VBoxContainer.new()
	forecast_rows.add_theme_constant_override("separation",6)
	add_child(forecast_rows)
	if provider.live!=null:
		var row := HBoxContainer.new()
		add_child(row)
		var city := LineEdit.new()
		city.name = "CitySearch"
		city.placeholder_text = "City for live weather"
		city.max_length = 128
		city.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(city)
		var search := Button.new()
		search.text = "Find city"
		search.pressed.connect(func(): provider.live.search(city.text))
		row.add_child(search)
		city.text_submitted.connect(func(value): provider.live.search(value))
		refresh_live = Button.new()
		refresh_live.text = "Refresh live weather"
		refresh_live.pressed.connect(provider.live.refresh)
		row.add_child(refresh_live)
		location_choices = OptionButton.new()
		location_choices.name = "LiveLocationChoices"
		location_choices.hide()
		location_choices.item_selected.connect(func(i): provider.live.choose(locations[i]))
		add_child(location_choices)
		provider.live.locations_found.connect(_locations_found)
		live_mode = CheckButton.new()
		live_mode.text = "Use live regional weather"
		live_mode.add_theme_color_override("font_color",Color("334632"))
		live_mode.add_theme_color_override("font_pressed_color",Color("334632"))
		live_mode.toggled.connect(func(enabled: bool):
			if enabled: provider.live.resume()
			else: provider.live.use_simulated())
		add_child(live_mode)
		connection_status = _label(provider.live.status,12)
		connection_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		add_child(connection_status)
		var credit := LinkButton.new()
		credit.text = "Weather data: Open-Meteo.com · CC BY 4.0"
		credit.uri = "https://open-meteo.com/"
		add_child(credit)
	var effects = provider.get_parent().get_node_or_null("WeatherEffects")
	if OS.has_feature("editor") and effects!=null:
		var preview := OptionButton.new()
		preview.name = "WeatherPreview"
		for choice in ["Follow garden weather","Clear","Showers","Rain & wind","Windy"]: preview.add_item(choice)
		preview.item_selected.connect(func(i: int): effects.set_preview("" if i==0 else preview.get_item_text(i)))
		add_child(preview)
		add_child(_label("Visual preview only · garden weather and time stay unchanged",12))

func refresh() -> void:
	if current_title == null: return
	var today: Dictionary = provider.current_weather()
	source_note.text = provider.source_description()
	if connection_status!=null: connection_status.text = provider.live.status
	if live_mode!=null:
		live_mode.disabled = provider.live.location.is_empty()
		live_mode.set_pressed_no_signal(provider.live.enabled)
		refresh_live.disabled = not provider.live.enabled
	place_title.text = provider.live.location.label+(" · offline" if today.source=="simulated_neighborhood" else "") if provider.live!=null and provider.live.enabled else provider.neighborhood_name
	current_title.text = "Today  %s  ·  %s" % [provider.temperature(today.temperature_c,fahrenheit),today.condition]
	current_details.text = "High %s  /  Low %s\nRain %s%% · %s mm/h now · %s mm daily forecast\nWind %s km/h · gusts %s km/h · from %s°\n%s · UTC" % [_temperature(today.high_c),_temperature(today.low_c),_number(today.rain_chance,"%d"),_number(today.rain_rate_mm_h,"%.2f"),_number(today.rainfall_mm,"%.2f"),_number(today.wind_kmh,"%.0f"),_number(today.wind_gust_kmh,"%.0f"),_number(today.wind_direction_degrees,"%.0f"),today.date]
	for child in forecast_rows.get_children():
		forecast_rows.remove_child(child)
		child.queue_free()
	for day in provider.forecast(5):
		var row := PanelContainer.new()
		var box := StyleBoxFlat.new()
		box.bg_color = Color("e8ddc2")
		box.set_corner_radius_all(8)
		box.content_margin_left = 12
		box.content_margin_right = 12
		box.content_margin_top = 8
		box.content_margin_bottom = 8
		row.add_theme_stylebox_override("panel",box)
		forecast_rows.add_child(row)
		var items := HBoxContainer.new()
		items.add_theme_constant_override("separation",12)
		row.add_child(items)
		var date_label := _label(day.weekday+"  "+str(day.date).substr(5),15)
		date_label.custom_minimum_size.x = 105
		items.add_child(date_label)
		var condition := _label(day.condition,15)
		condition.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		items.add_child(condition)
		var temperatures := _label("%s / %s" % [_temperature(day.high_c),_temperature(day.low_c)],15)
		temperatures.custom_minimum_size.x = 120
		items.add_child(temperatures)
		var rain := _label("%s%% · %s mm" % [_number(day.rain_chance,"%d"),_number(day.rainfall_mm,"%.1f")],14,Color("476a7a"))
		rain.custom_minimum_size.x = 80
		items.add_child(rain)

func _locations_found(values: Array[Dictionary]) -> void:
	locations = values
	location_choices.clear()
	for value in values: location_choices.add_item(value.label)
	location_choices.visible = not values.is_empty()
	# Do not auto-select/persist the first result: the player explicitly chooses.
	location_choices.select(-1)
