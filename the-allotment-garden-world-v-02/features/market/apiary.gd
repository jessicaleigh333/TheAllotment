extends Node3D
## One optional local colony. Timing and radius are playtest settings.
const Growth := preload("res://features/market/plant_growth.gd")
const Store := preload("res://features/market/market_store.gd")
const FORAGE_RADIUS := 16.0
const BATCH_SECONDS := 60
const POSITION := Vector3(6,.12,45)
var garden
var bees: Array[Node3D] = []
var target := Vector3.ZERO
var next_check := 0.0
var elapsed := 0.0
var status := "Looking for flowers"
var seconds := 0.0

func _ready() -> void:
	position = POSITION
	var art := preload("res://assets/garden_art/garden_library.gd")
	var builder := art.Builder.new()
	for level in 9:
		var radius := .31-.0027*level*level
		builder.lathe(PackedVector2Array([Vector2(0,0),Vector2(radius,.01),Vector2(radius+.013,.04),Vector2(radius,.075),Vector2(0,.075)]),Vector3.UP*level*.067,3,Color("d9ac5b"),20)
	builder.box(Vector3(0,.1,.31),Vector3(.12,.06,.025),.01,4,Color("41281f"))
	var hive := MeshInstance3D.new()
	hive.mesh = builder.mesh()
	add_child(hive)
	var insect := art.Builder.new()
	insect.beam(Vector3.LEFT*.018,Vector3.RIGHT*.018,.011,4,Color("f5b332"))
	for side in [-1,1]:
		insect.beam(Vector3.RIGHT*side*.006,Vector3.RIGHT*side*.011,.012,4,Color("302620"))
		insect.leaf(Vector3.ZERO,Vector3(0,.6,side),.023,.014,Color("d2ecfa"))
	var mesh := insect.mesh()
	for i in 4:
		var bee := MeshInstance3D.new()
		bee.mesh = mesh
		bee.visible = false
		add_child(bee)
		bees.append(bee)
	seconds = Store.new().data.get("foraging",0)

func find_flower(weather: Dictionary, sun: bool) -> bool:
	status = "Waiting for dry daylight in the growing season"
	var month: int = Time.get_datetime_dict_from_datetime_string(weather.date+"T12:00:00",false).month
	if not sun or weather.condition_index in [3,4,5] or month<3 or month>10: return false
	status = "Grow mature cosmos, daisies, lavender or sunflowers nearby"
	var nearest := FORAGE_RADIUS
	for group in [garden.roots.garden,garden.starter_roots.garden]:
		for plant in group.get_children():
			if not plant.has_meta("growth_record") or plant.current_stage!=4: continue
			var record: Dictionary = plant.get_meta("growth_record")
			if record.get("indoor",false) or Growth.species(record.id) not in ["cosmos","daisy","lavender","sunflower"]: continue
			var distance := position.distance_to(plant.position)
			if distance>=nearest: continue
			target = plant.position-position+Vector3.UP*plant.current_growth_state.height
			nearest = distance
	if nearest>=FORAGE_RADIUS: return false
	status = "Foraging"
	return true

func _process(delta: float) -> void:
	elapsed += delta
	next_check -= delta
	if next_check<=0:
		next_check = 2
		var weather: Dictionary = garden.world.get_node("GardenWeather").current_weather()
		var flying := find_flower(weather,garden.world.garden_lighting.night_amount<.35)
		for bee in bees: bee.visible = flying
	if not bees[0].visible: return
	var before := int(seconds)
	seconds = minf(BATCH_SECONDS,seconds+delta)
	if before!=int(seconds) and int(seconds)%10==0:
		var store := Store.new()
		var next := store.data.duplicate(true)
		next.foraging = int(seconds)
		store._commit(next)
	for i in bees.size():
		var t := elapsed+i*1.7
		var start := Vector3(0,.18,.35)
		var travel := .5-.5*cos(t*1.2)
		bees[i].position = start.lerp(target,travel)+Vector3(.09*sin(7*t),sin(PI*travel)*.68+.05*cos(6*t),.09*cos(4*t))
		bees[i].rotation.y = t*3
