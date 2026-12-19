extends Button
## Original vector pictograms with a soft focus ring; fixed screen-space size.
var word := "Inspect"
var kind := "inspect"
var status: Dictionary={}
func _ready() -> void:
	custom_minimum_size=Vector2(52,52)
	size=custom_minimum_size
	tooltip_text=word
	accessibility_name=word
	focus_mode=Control.FOCUS_ALL
	mouse_filter=Control.MOUSE_FILTER_STOP
	for state in ["normal","hover","pressed","focus","disabled"]: add_theme_stylebox_override(state,StyleBoxEmpty.new())
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)

func set_status(value: Dictionary) -> void:
	status=value
	disabled=not value.get("enabled",true)
	accessibility_description=value.get("description","")
	queue_redraw()

func _draw() -> void:
	var c:=size*.5
	var focused:=is_hovered() or has_focus()
	var ink: Color=status.get("color",Color("d0b67e")) if focused else Color("d0b67e")
	if disabled: ink=Color("8d9580")
	draw_circle(c+Vector2(1,2),24,Color(0,0,0,.35))
	draw_circle(c,23,Color(.09,.15,.09,.94))
	draw_arc(c,23,0,TAU,48,ink,1.7 if focused else 1.1,true)
	match kind:
		"water":
			draw_style_box(_can_box(ink),Rect2(c+Vector2(-11,-4),Vector2(17,14)))
			draw_arc(c+Vector2(6,1),7,-PI*.5,PI*.5,16,ink,2,true)
			draw_polyline(PackedVector2Array([c+Vector2(-10,0),c+Vector2(-18,-6),c+Vector2(-17,-9)]),ink,2,true)
			draw_line(c+Vector2(-4,-4),c+Vector2(-4,-12),ink,2,true)
			draw_line(c+Vector2(-9,-12),c+Vector2(1,-12),ink,2,true)
		"inspect":
			draw_arc(c+Vector2(-3,-3),9,0,TAU,24,ink,2,true)
			draw_line(c+Vector2(4,4),c+Vector2(13,13),ink,3,true)
		"harvest":
			for x in [-6,6]: draw_arc(c+Vector2(x,9),4,0,TAU,16,ink,1.8,true)
			draw_line(c+Vector2(-5,5),c+Vector2(9,-12),ink,2,true)
			draw_line(c+Vector2(5,5),c+Vector2(-9,-12),ink,2,true)
		"move":
			for direction in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
				var end: Vector2=c+direction*13
				draw_line(c,end,ink,1.8,true)
				draw_line(end,end-direction*5+direction.orthogonal()*4,ink,1.8,true)
				draw_line(end,end-direction*5-direction.orthogonal()*4,ink,1.8,true)
	if focused and not str(status.get("mark","")).is_empty():
		draw_string(get_theme_default_font(),c+Vector2(13,-11),status.mark,HORIZONTAL_ALIGNMENT_LEFT,-1,13,ink)

func _can_box(ink: Color) -> StyleBoxFlat:
	var box:=StyleBoxFlat.new()
	box.bg_color=Color(0,0,0,0)
	box.border_color=ink
	box.set_border_width_all(2)
	box.set_corner_radius_all(3)
	return box
