extends Node
## Original deterministic noise loops; no external recordings or network requests.
static var rain_loop: AudioStreamWAV
static var wind_loop: AudioStreamWAV
var rain := AudioStreamPlayer.new()
var wind := AudioStreamPlayer.new()

func _ready() -> void:
	if rain_loop==null:
		rain_loop = make_loop(81,false)
		wind_loop = make_loop(82,true)
	rain.stream = rain_loop
	wind.stream = wind_loop
	add_child(rain)
	add_child(wind)

func levels(rain_rate: float, wind_speed: float, volume: float, muted: bool, sheltered: bool) -> void:
	for pair in [[rain,clampf(rain_rate/4.5,0,1)],[wind,clampf(wind_speed/12,0,1)]]:
		var gain: float = pair[1]*volume*(.35 if sheltered else 1.0)
		var audible := not muted and gain>.001
		pair[0].volume_db = linear_to_db(maxf(gain,.0001))-13
		if audible and not pair[0].playing: pair[0].play()
		elif not audible and pair[0].playing: pair[0].stop()

static func make_loop(seed_value: int, low_pass: bool) -> AudioStreamWAV:
	const RATE := 16000
	const COUNT := RATE*4
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	var bytes := PackedByteArray()
	bytes.resize(COUNT*2)
	var filtered := 0.0
	for i in COUNT:
		filtered = lerpf(filtered,random.randf_range(-1,1),.04 if low_pass else .72)
		var envelope := .72+.18*sin(TAU*i/COUNT)+.10*cos(TAU*3*i/COUNT)
		# Small edge fades prevent clicks at the looping boundary.
		var fade := minf(1,minf(i/128.0,(COUNT-1-i)/128.0))
		bytes.encode_s16(i*2,int(clampf(filtered*envelope*fade,-1,1)*20000))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = bytes
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = COUNT
	return stream
