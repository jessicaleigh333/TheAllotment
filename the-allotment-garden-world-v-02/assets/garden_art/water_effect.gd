extends Node3D

static var brook: AudioStreamWAV
var audio := AudioStreamPlayer3D.new()
var rings: Array[MeshInstance3D] = []
var drops: Array[MeshInstance3D] = []
var elapsed := 0.0
var reduced := false

func _ready() -> void:
	name = "WaterEffect"
	var settings := ConfigFile.new()
	settings.load("user://title_settings.cfg")
	reduced = settings.get_value("title","reduced_motion",false)
	var ring := TorusMesh.new()
	ring.inner_radius = .94
	ring.outer_radius = 1
	ring.rings = 16
	ring.ring_segments = 4
	var bead := SphereMesh.new()
	bead.radius = .014
	bead.height = .034
	bead.radial_segments = 6
	bead.rings = 3
	var foam := StandardMaterial3D.new()
	foam.albedo_color = Color("c3eff9")
	foam.roughness = .13
	for tier in 2:
		for i in 6:
			var angle := TAU*i/6
			var impact: Vector3 = Vector3(cos(angle),0,sin(angle))*[.87,.49][tier]+Vector3.UP*[.43,1.31][tier]
			for shape in [ring,bead]:
				var node := MeshInstance3D.new()
				node.mesh = shape
				node.material_override = foam
				node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(node)
				node.position = impact
				if shape == ring: rings.append(node)
				else: drops.append(node)
	if brook == null: brook = _water_loop()
	audio.stream = brook
	audio.max_distance = 14
	audio.unit_size = 2
	audio.volume_db = -17
	add_child(audio)

func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	var distance := camera.global_position.distance_to(global_position) if camera else INF
	visible = not reduced and distance < 22
	var audible := distance < 14 and get_parent().get_parent().has_meta("placement_record")
	if audio.playing != audible: audio.playing = audible
	if not visible: return
	elapsed += delta
	for i in rings.size():
		var t := fposmod(elapsed*1.7+i*.381,1.0)
		rings[i].scale = Vector3.ONE*(.02+.086*t)
		drops[i].position.y = rings[i].position.y+.4*t*(1-t)
		drops[i].visible = distance < 12

static func _water_loop() -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.mix_rate = 22050
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	var bytes := PackedByteArray()
	bytes.resize(4*stream.mix_rate)
	var rng := RandomNumberGenerator.new()
	rng.seed = 68
	var flow := 0.0
	for i in 2*stream.mix_rate:
		flow = .83*flow+.17*rng.randf_range(-1,1)
		bytes.encode_s16(2*i,int(flow*22000*(.9+.1*sin(TAU*i/stream.mix_rate))))
	stream.data = bytes
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = 2*stream.mix_rate
	return stream
