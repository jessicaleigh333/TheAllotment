extends SceneTree

const FOREST := Color("#183B2B")
const FOREST_DEEP := Color("#11291F")
const FOREST_HOVER := Color("#315B42")
const GOLD := Color("#C5A76A")
const IVORY := Color("#F5E8C9")
const PARCHMENT := Color("#EEDDB6")
const INK := Color("#26382A")
const MUTED := Color("#9BA997")

func panel(bg: Color, edge: Color, border: int = 1, radius: int = 8, pad: int = 12) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = edge
	s.set_border_width_all(border)
	s.set_corner_radius_all(radius)
	s.content_margin_left = pad
	s.content_margin_right = pad
	s.content_margin_top = pad
	s.content_margin_bottom = pad
	return s

func _initialize() -> void:
	var theme := Theme.new()
	theme.default_font_size = 18
	theme.set_constant("separation", "HBoxContainer", 10)
	theme.set_constant("separation", "VBoxContainer", 10)
	theme.set_constant("h_separation", "GridContainer", 10)
	theme.set_constant("v_separation", "GridContainer", 10)
	for kind in ["Button", "OptionButton", "MenuButton", "CheckButton", "CheckBox"]:
		theme.set_stylebox("normal", kind, panel(FOREST, GOLD))
		theme.set_stylebox("hover", kind, panel(FOREST_HOVER, GOLD, 2))
		theme.set_stylebox("pressed", kind, panel(FOREST_DEEP, GOLD, 2))
		theme.set_stylebox("disabled", kind, panel(FOREST_DEEP, MUTED))
		var focus := panel(Color.TRANSPARENT, Color("#FFE2A1"), 3, 8, 0)
		focus.draw_center = false
		theme.set_stylebox("focus", kind, focus)
		for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			theme.set_color(state, kind, IVORY)
		theme.set_color("font_disabled_color", kind, MUTED)
	theme.set_stylebox("panel", "PanelContainer", panel(FOREST_DEEP, GOLD, 1, 12, 16))
	theme.set_stylebox("panel", "Panel", panel(FOREST_DEEP, GOLD, 1, 12, 16))
	theme.set_type_variation("ParchmentPanel", "PanelContainer")
	theme.set_stylebox("panel", "ParchmentPanel", panel(PARCHMENT, GOLD, 1, 10, 16))
	theme.set_type_variation("ParchmentLabel", "Label")
	theme.set_color("font_color", "ParchmentLabel", INK)
	theme.set_type_variation("MenuHeading", "Label")
	theme.set_font_size("font_size", "MenuHeading", 30)
	theme.set_color("font_color", "MenuHeading", IVORY)
	theme.set_color("font_color", "Label", IVORY)
	for kind in ["LineEdit", "TextEdit"]:
		theme.set_stylebox("normal", kind, panel(IVORY, GOLD, 1, 8, 10))
		theme.set_stylebox("focus", kind, panel(IVORY, FOREST_HOVER, 2, 8, 10))
		theme.set_color("font_color", kind, INK)
		theme.set_color("font_placeholder_color", kind, Color("#526352"))
		theme.set_color("caret_color", kind, INK)
		theme.set_color("selection_color", kind, Color("#B3C0A1"))
	theme.set_stylebox("panel", "PopupMenu", panel(FOREST_DEEP, GOLD))
	theme.set_stylebox("hover", "PopupMenu", panel(FOREST_HOVER, GOLD, 1, 4, 8))
	theme.set_color("font_color", "PopupMenu", IVORY)
	for kind in ["VScrollBar", "HScrollBar"]:
		theme.set_stylebox("scroll", kind, panel(FOREST_DEEP, FOREST, 0, 6, 3))
		theme.set_stylebox("grabber", kind, panel(GOLD, GOLD, 0, 6, 3))
		theme.set_stylebox("grabber_highlight", kind, panel(IVORY, GOLD, 0, 6, 3))
		theme.set_stylebox("grabber_pressed", kind, panel(GOLD, GOLD, 0, 6, 3))
	var path := "res://allotment_shared_theme.tres"
	var error := ResourceSaver.save(theme, path)
	if error != OK:
		push_error("Theme save failed: %s" % error)
		quit(1)
		return
	var loaded := load(path) as Theme
	if loaded == null or not loaded.has_stylebox("normal", "Button") or not loaded.has_stylebox("panel", "ParchmentPanel"):
		push_error("Theme reload validation failed")
		quit(1)
		return
	print("Theme saved and reloaded; Button and ParchmentPanel styles verified.")
	quit(0)
