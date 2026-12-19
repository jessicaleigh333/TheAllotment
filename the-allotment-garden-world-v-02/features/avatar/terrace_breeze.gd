extends Node2D
## Botanical foreground for the Atelier terrace. Coordinates use a 720-high canvas.
var elapsed := 0.0
var reduced := false
var rng := RandomNumberGenerator.new()
var glow_age := 0.0
var glow_duration := 1.9
var origin := Vector2(.113,.414)
var drift := Vector2(.006,-.012)
var focus: ShaderMaterial

func _ready() -> void:
	name = "TerraceBreeze"
	focus = get_parent().material as ShaderMaterial
	get_parent().resized.connect(_fit)
	visibility_changed.connect(_activate)
	_fit()
	_activate()

func _fit() -> void:
	var area: Vector2 = get_parent().size
	position = Vector2(0,area.y)
	scale = Vector2.ONE * minf(area.y / 720.0,area.x / 1030.0)

func _activate() -> void:
	var settings := ConfigFile.new()
	reduced = settings.load("user://title_settings.cfg") == OK and bool(settings.get_value("title","reduced_motion",false))
	set_process(is_visible_in_tree() and not reduced)
	if reduced:
		elapsed = 0.0
		focus.set_shader_parameter("firefly",Vector3.ZERO)
		queue_redraw()

func _process(delta: float) -> void:
	elapsed += delta
	glow_age += delta
	if glow_age >= glow_duration:
		glow_age = -rng.randf_range(1.35,3.9)
		glow_duration = rng.randf_range(1.55,2.4)
		origin = Vector2(rng.randf_range(.094,.17),rng.randf_range(.32,.452))
		drift = Vector2(rng.randf_range(-.009,.009),rng.randf_range(-.02,-.008))
	var t := clampf(glow_age/glow_duration,0,1)
	var spot := origin + drift*t + Vector2(.0018*sin(t*TAU),0)
	var intensity := sin(t*PI)*sin(t*PI)
	focus.set_shader_parameter("firefly",Vector3(spot.x,spot.y,intensity))
	queue_redraw()

func _draw() -> void:
	_frond(Vector2(-14,14),Vector2(17,-167),Vector2(106,-156),.6,Color("59652e"),.82)
	_frond(Vector2(-9,25),Vector2(54,-133),Vector2(186,-81),1.9,Color("364b23"),1.0)
	_frond(Vector2(-3,30),Vector2(20,-56),Vector2(127,-35),3.5,Color("53642c"),.69)

func _point(base: Vector2, bend: Vector2, tip: Vector2, t: float, phase: float) -> Vector2:
	var wind := sin(elapsed*1.24 + phase*.24 - t*.86) + .33*sin(elapsed*2.07 + phase - t)
	return base.bezier_interpolate(bend,bend.lerp(tip,.34),tip,t) + Vector2(4.8,3.8)*wind*t*t

func _frond(base: Vector2, bend: Vector2, tip: Vector2, phase: float, tint: Color, weight: float) -> void:
	var prev := base
	for i in range(1,23):
		var t := i/22.0
		var p := _point(base,bend,tip,t,phase)
		var axis := (p-prev).normalized()
		draw_line(prev,p,Color("99a055"),maxf(.7,2.6*(1-t)),true)
		prev = p
		if i < 3: continue
		var length := (7.0+30.0*pow(maxf(0.0,sin(t*PI)),.78))*weight
		for side: int in [-1,1]:
			var angle := side*(1.06-.59*t+.058*sin(i*3.7+phase)+.025*sin(elapsed*1.7-t*3.0+phase))
			var start := p-axis*(2.1 if side==1 else 0.0)
			var along := axis.rotated(angle)*length
			var across := along.orthogonal()*.136
			var middle := start+along*.47+across*side*.42
			var colour := tint.lerp(Color("b4bc56"),.12+.27*t+.07*sin(i*2.13+side+phase))
			var end := start+along
			var near := start+along*.19+across*side*.23
			var far := start+along*.72+across*side*.35
			var outline := PackedVector2Array([start,near-across*.67,middle-across,far-across*.66,end,far+across*.6,middle+across,near+across*.64,start])
			draw_colored_polygon(outline.slice(0,8),colour)
			draw_colored_polygon(PackedVector2Array([start,outline[1],outline[2],outline[3],end,middle]),colour.darkened(.21))
			draw_polyline(outline,Color(colour,.48),.62,true)
			draw_line(start,middle,Color(colour.lightened(.22),.7),.62,true)
