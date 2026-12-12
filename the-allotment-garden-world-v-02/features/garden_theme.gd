extends RefCounted

static func build() -> Theme:
	var theme := Theme.new()
	for state in ["normal", "hover", "pressed", "focus", "disabled", "panel"]:
		var frame := StyleBoxFlat.new()
		frame.bg_color = Color("315942") if state == "hover" else Color("16382efa")
		if state == "pressed": frame.bg_color = Color("70522e")
		frame.draw_center = state != "focus"
		frame.border_color = Color("ffe09b") if state in ["hover", "focus"] else Color("b3975e")
		frame.set_border_width_all(2 if state == "focus" else 1)
		frame.set_corner_radius_all(7)
		frame.content_margin_left = 10
		frame.content_margin_right = 10
		frame.content_margin_top = 6
		frame.content_margin_bottom = 6
		theme.set_stylebox(state, "PanelContainer" if state == "panel" else "Button", frame)
	for type in ["Label", "Button"]:
		theme.set_color("font_color", type, Color("fff0cb"))
	return theme
