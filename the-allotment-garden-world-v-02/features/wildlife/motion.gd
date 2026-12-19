extends RefCounted
## A point is a flight group at distance, one bird for small gatherings.
## Positions are metres relative to a clear aerial volume over the roost.
const CELL := 8.0
const K: int = preload("res://features/wildlife/species.gd").STARLING.neighbours
const STEP := .10
const MAX_ACCEL := 8.0
const MAX_SPEED := 14.0
const MIN_SPEED := 6.0
var points := PackedVector3Array()
var previous := PackedVector3Array()
var velocities := PackedVector3Array()
var last_velocity := PackedVector3Array()
var banks := PackedFloat32Array()
var grid := {}
var age := 0.0
var threat := true
var roost := Vector3.ZERO
var steering := Vector3(10,0,0)
var rng := RandomNumberGenerator.new()
var next_turn := 0.0
var offsets: Array[Vector3i] = []

func _init() -> void:
	for x in range(-1,2):
		for y in range(-1,2):
			for z in range(-1,2):
				offsets.append(Vector3i(x,y,z))

func start(n: int, seed_value: int) -> void:
	rng.seed = seed_value
	age = 0
	next_turn = 0
	points.clear()
	velocities.clear()
	banks.clear()
	steering = Vector3(10,0,0)
	for i in n:
		var p := Vector3(rng.randfn(0,12),rng.randfn(0,4),rng.randfn(0,5))
		points.append(Vector3(clampf(p.x,-30,30),clampf(p.y,-10,10)+sin(p.x*.14)*6,clampf(p.z,-13,13)))
		velocities.append(Vector3(9,rng.randf_range(-1,1),rng.randf_range(-1,1)))
		banks.append(0.)
	previous = points.duplicate()
	last_velocity = velocities.duplicate()
	index_points()

func index_points() -> void:
	grid.clear()
	for i in points.size():
		var key := Vector3i((points[i]/CELL).floor())
		if not grid.has(key): grid[key] = []
		grid[key].append(i)

func nearest(i: int) -> PackedInt32Array:
	var ids := PackedInt32Array()
	var distances := PackedFloat32Array()
	var p := points[i]
	var key := Vector3i((p/CELL).floor())
	for offset in offsets:
		var bucket = grid.get(key+offset)
		if bucket == null: continue
		for j in bucket:
			if j == i: continue
			var d := p.distance_squared_to(points[j])
			if ids.size() == K and d >= distances[K-1]: continue
			var rank := distances.bsearch(d)
			ids.insert(rank,j)
			distances.insert(rank,d)
			if ids.size() > K:
				ids.resize(K)
				distances.resize(K)
	return ids

func step() -> void:
	age += STEP
	if age >= next_turn:
		next_turn = age+rng.randf_range(2.1,5.4)
		var angle := rng.randf_range(-1.16,1.16)
		steering = steering.rotated(Vector3.UP,angle)
		steering.y = rng.randf_range(-5,5)
	var center := Vector3.ZERO
	for p in points: center += p
	center /= points.size()
	var home := roost-center
	var goal := (steering+Vector3(home.x*.42,home.y*.69,home.z*.62)).normalized()*10.
	var pulse := fposmod(age,26.)
	var intruder := center+Vector3((pulse-11.)*15.,1,-2)
	var new_v := PackedVector3Array()
	var new_p := PackedVector3Array()
	for i in points.size():
		var p := points[i]
		var v := velocities[i]
		var ids := nearest(i)
		var cohesion := Vector3.ZERO
		var alignment := Vector3.ZERO
		var separation := Vector3.ZERO
		for j in ids:
			var offset := points[j]-p
			cohesion += offset
			alignment += velocities[j]-v
			var d := offset.length()
			if d < 4.4: separation -= offset/maxf(.01,d)*(4.4-d)*2.1
		# Leaders turn first. A slow-moving change in heading passes along the group.
		var lead := clampf(.59+(p-center).dot(v.normalized())*.023,.12,1.)
		var steer := (goal-v)*lead + (center-p)*.029 + separation
		steer.y += (p.x-center.x)*.19*steering.y/5.
		if not ids.is_empty(): steer += (alignment*1.9+cohesion*.24)/ids.size()
		if threat and pulse > 7 and pulse < 15:
			var away := p-intruder
			steer += away.normalized()*maxf(0.,16.-away.length())*1.35
		# Leave clearance over the hedge and tree canopy, including during a dive.
		var future := p+v*1.6
		steer.y -= signf(future.y)*maxf(0,absf(future.y)-13.)*2.4
		steer.z -= signf(future.z)*maxf(0,absf(future.z)-34.)*1.2
		steer.x -= signf(future.x)*maxf(0,absf(future.x)-48.)*.9
		var acc := steer.limit_length(MAX_ACCEL)
		var velocity := v+acc*STEP
		velocity = velocity.normalized()*clampf(velocity.length(),MIN_SPEED,MAX_SPEED)
		var bank := clampf(v.normalized().cross(acc).y*.15,-1.,1.)
		banks[i] = lerpf(banks[i],bank,.29)
		new_v.append(velocity)
		new_p.append(p+velocity*STEP)
	previous = points
	points = new_p
	last_velocity = velocities
	velocities = new_v
	index_points()
