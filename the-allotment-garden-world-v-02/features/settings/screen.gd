extends VBoxContainer
var world
var status: Label
func _ready() -> void:
 var description := Label.new()
 description.text = "Local save vault\nYour garden stays on this computer.\nNo account or internet connection needed."
 description.add_theme_color_override("font_color",Color("334632"))
 add_child(description)
 status = Label.new()
 status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 status.add_theme_color_override("font_color",Color("334632"))
 add_child(status)
 var save_button := Button.new()
 save_button.text = "Save garden now"
 save_button.pressed.connect(func() -> void:
  world.local_vault.save()
  status.text = world.local_vault.status)
 add_child(save_button)
 var folder := Button.new()
 folder.text = "Open my save folder"
 folder.pressed.connect(_open_save_folder)
 add_child(folder)
 var smoothing := Button.new()
 smoothing.name = "SmoothEdges"
 smoothing.theme = preload("res://features/garden_theme.gd").build()
 smoothing.toggle_mode = true
 smoothing.toggled.connect(func(enabled: bool) -> void:
  get_viewport().msaa_3d = Viewport.MSAA_2X if enabled else Viewport.MSAA_DISABLED
  smoothing.text = "Smooth edges · 2×" if enabled else "Smooth edges · Off")
 smoothing.text = "Smooth edges · Off"
 smoothing.button_pressed = get_viewport().msaa_3d != Viewport.MSAA_DISABLED
 smoothing.tooltip_text = "Turn off for faster rendering. Applies until you quit."
 add_child(smoothing)
 for entry in [["Weather visuals","visuals"],["Weather sounds","sounds"]]:
  var setting := CheckButton.new()
  setting.text = entry[0]
  setting.add_theme_color_override("font_color",Color("334632"))
  setting.add_theme_color_override("font_pressed_color",Color("334632"))
  var configuration := ConfigFile.new()
  configuration.load("user://title_settings.cfg")
  setting.button_pressed = bool(configuration.get_value("weather",entry[1],true))
  setting.toggled.connect(_set_weather_setting.bind(str(entry[1])))
  add_child(setting)
 status.text = world.local_vault.status if world != null else "Open this panel from your garden."
 save_button.disabled = world == null
 folder.disabled = world == null

func _set_weather_setting(enabled: bool, key: String) -> void:
 var config := ConfigFile.new()
 config.load("user://title_settings.cfg")
 config.set_value("weather",key,enabled)
 config.save("user://title_settings.cfg")
 if world!=null and world.get_node_or_null("WeatherEffects")!=null: world.get_node("WeatherEffects").refresh_preferences()

func _open_save_folder() -> void:
 var path := ProjectSettings.globalize_path(world.local_vault.save_root)
 if DirAccess.make_dir_recursive_absolute(path) != OK:
  status.text = "Your local save folder could not be created."
  return
 if OS.shell_open(path) != OK:
  status.text = "Your local save folder could not be opened."
