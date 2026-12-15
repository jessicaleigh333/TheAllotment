extends Node3D
## Bounded Compatibility-renderer rain, impacts, roof shelter, wind and ambience.
## Visual previews never change provider time, recorded rainfall or player saves.
const Builder := preload("res://assets/garden_art/mesh_builder.gd")
const Audio := preload("res://features/weather/weather_audio.gd")
const MAX_DROPS := 512
const MAX_SPLASHES := 64
const RAY_BUDGET := 16
const WIDTH := 24.0
const HEIGHT := 24.0
var world
var provider
var drops := MultiMeshInstance3D.new()
var splashes := MultiMeshInstance3D.new()
var audio := Audio.new()
var seeds: Array[Vector3] = []
var rain_positions: Array[Vector3] = []
var previous_above: Array[bool] = []
var impacts: Array[Dictionary] = []
var shelters: Array[Node3D] = []
var ground_cache := {}
var sample := {}
var preview := {}
var preview_label := ""
var elapsed := 0.0
var rain_rate := 0.0
var wind_velocity := Vector3.ZERO
var reduced := false
var visuals := true
var sounds := true
var muted := false
var volume := .55
var preference_timer := 0.0
var shelter_timer := 0.0
var last_cache_center := Vector3.INF
var ray_count := 0
var splash_cursor := 0
var preview_badge := Label.new()
var source_badge := Label.new()

func configure(target, weather) -> void:
	world = target
	provider = weather
	name = "WeatherEffects"
	drops.name = "Rain"
	splashes.name = "RainImpacts"
	var streak := CylinderMesh.new()
	streak.top_radius = .006
	streak.bottom_radius = .006
	streak.height = .48
	streak.radial_segments = 4
	streak.rings = 1
	var ring := TorusMesh.new()
	ring.inner_radius = .025
	ring.outer_radius = .045
	ring.rings = 8
	ring.ring_segments = 3
	for pair in [[drops,streak,MAX_DROPS],[splashes,ring,MAX_SPLASHES]]:
		var mesh := MultiMesh.new()
		mesh.transform_format = MultiMesh.TRANSFORM_3D
		mesh.instance_count = pair[2]
		mesh.visible_instance_count = 0
		mesh.mesh = pair[1]
		pair[0].multimesh = mesh
		pair[0].custom_aabb = AABB(Vector3(-48,-48,-48),Vector3(96,96,96))
		pair[0].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pair[0].physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.albedo_color = Color(.67,.83,.95,.55)
		pair[0].material_override = material
		add_child(pair[0])
	add_child(audio)
	var badge_layer := CanvasLayer.new()
	badge_layer.layer = 0
	add_child(badge_layer)
	badge_layer.add_child(preview_badge)
	preview_badge.position = Vector2(95,80)
	preview_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview_badge.add_theme_color_override("font_color",Color("fff2c9"))
	preview_badge.add_theme_color_override("font_shadow_color",Color("24342c"))
	preview_badge.add_theme_constant_override("shadow_offset_x",1)
	preview_badge.add_theme_constant_override("shadow_offset_y",1)
	preview_badge.hide()
	badge_layer.add_child(source_badge)
	source_badge.position = Vector2(95,105)
	source_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	source_badge.add_theme_color_override("font_color",Color("fff2c9"))
	source_badge.add_theme_color_override("font_shadow_color",Color("24342c"))
	source_badge.add_theme_constant_override("shadow_offset_x",1)
	source_badge.add_theme_constant_override("shadow_offset_y",1)
	var random := RandomNumberGenerator.new()
	random.seed = 810081
	for i in MAX_DROPS:
		seeds.append(Vector3(random.randf()-.5,random.randf(),random.randf()-.5))
		rain_positions.append(Vector3.ZERO)
		previous_above.append(false)
	for i in MAX_SPLASHES: impacts.append({"position":Vector3.ZERO,"age":1.0})
	refresh_shelters()
	refresh_preferences()
	provider.weather_changed.connect(refresh_weather)
	refresh_weather()

func refresh_preferences() -> void:
	var settings := ConfigFile.new()
	settings.load("user://title_settings.cfg")
	reduced = bool(settings.get_value("title","reduced_motion",false))
	visuals = bool(settings.get_value("weather","visuals",true))
	sounds = bool(settings.get_value("weather","sounds",true))
	muted = bool(settings.get_value("title","muted",false))
	volume = clampf(float(settings.get_value("title","volume",.55)),0,1)
	Builder.set_reduced_motion(reduced)
	if not sample.is_empty(): refresh_weather()

func refresh_shelters() -> void:
	shelters.clear()
	for node in get_tree().get_nodes_in_group("weather_shelters"):
		if node is Node3D and node.get_world_3d()==get_world_3d() and world.is_ancestor_of(node): shelters.append(node)
	ground_cache.clear()

func refresh_weather() -> void:
	source_badge.text = provider.source_badge()
	var value: Dictionary = provider.current_weather() if preview.is_empty() else preview
	if valid_sample(value):
		sample = value.duplicate(true)
		_apply(sample)

static func valid_sample(value: Dictionary) -> bool:
	for spec in [["rain_rate_mm_h",0,1e8],["wind_kmh",0,400],["wind_direction_degrees",0,360]]:
		var number = value.get(spec[0])
		if not (number is int or number is float) or not is_finite(number) or number<spec[1] or number>spec[2]: return false
	return true

func set_preview(kind: String) -> void:
	preview_label = kind
	preview_badge.text = "Weather preview · "+kind
	preview_badge.visible = kind!=""
	preview = {}
	if kind!="":
		preview = {"rain_rate_mm_h":4.5 if kind=="Rain & wind" else (1.0 if kind=="Showers" else 0.0),
			"wind_kmh":36.0 if kind in ["Rain & wind","Windy"] else 6.0,"wind_direction_degrees":225.0,
			"condition_index":4 if kind=="Rain & wind" else (3 if kind=="Showers" else (5 if kind=="Windy" else 0))}
	refresh_weather()

func _apply(value: Dictionary) -> void:
	rain_rate = float(value.rain_rate_mm_h)
	var radians := deg_to_rad(float(value.wind_direction_degrees))
	# Meteorological FROM bearing; north is -Z, east +X in the garden.
	wind_velocity = Vector3(-sin(radians),0,cos(radians))*float(value.wind_kmh)/3.6
	Builder.set_weather_wind(Vector2(wind_velocity.x,wind_velocity.z),wind_velocity.length() if visuals else 0.0)
	var cloud: float = [0.0,.2,.65,.75,.9,.25][clampi(int(value.get("condition_index",0)),0,5)]
	if value.get("cloud_cover") is float or value.get("cloud_cover") is int: cloud = clampf(float(value.cloud_cover)/100,0,1)
	if world.garden_lighting!=null: world.garden_lighting.set_weather_cloud(cloud if visuals else 0.0)
	drops.visible = visuals and not reduced and rain_rate>0
	splashes.visible = drops.visible
	_update_audio()

func surface_height(point: Vector3, physics_samples: bool = true) -> float:
	var key := Vector2i(floori(point.x/2.0),floori(point.z/2.0))
	if not ground_cache.has(key) and physics_samples and ray_count<RAY_BUDGET:
		ray_count += 1
		var center := Vector3((key.x+.5)*2,100,(key.y+.5)*2)
		var query := PhysicsRayQueryParameters3D.create(center,center-Vector3.UP*160,1)
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		ground_cache[key] = float(hit.position.y) if not hit.is_empty() else 0.0
	var height: float = ground_cache.get(key,0.0)
	# Existing glass roofs have frame/wall collision only. Their actual authored
	# pitched roof provides weather shelter independently of avatar collision.
	for node in shelters:
		if not is_instance_valid(node): continue
		var local: Vector3 = node.to_local(Vector3(point.x,node.global_position.y,point.z))
		var id: String = node.get_meta("garden_asset","")
		if id in ["shed","greenhouse"] and absf(local.x)<1.88 and absf(local.z)<2.25:
			var roof := Vector3(local.x,3.3-.9*absf(local.x)/1.88,local.z)
			height = maxf(height,node.to_global(roof).y)
		elif id=="stall" and absf(local.x)<1.7 and absf(local.z)<1.05:
			var roof := 2.5+.3*sin((local.z+1.05)/2.1*PI)
			height = maxf(height,node.to_global(Vector3(local.x,roof,local.z)).y)
	return height

func sheltered(point: Vector3) -> bool:
	return surface_height(point,false)>point.y+.3

func _update_audio() -> void:
	if world==null or world.camera==null: return
	audio.levels(rain_rate,wind_velocity.length(),volume,muted or not sounds,sheltered(world.camera.global_position))

func _process(delta: float) -> void:
	if world==null or world.camera==null: return
	preference_timer += delta
	shelter_timer += delta
	if preference_timer>=1:
		preference_timer = 0
		refresh_preferences()
	if shelter_timer>=2:
		shelter_timer = 0
		refresh_shelters()
	if not drops.visible: return
	elapsed += delta
	ray_count = 0
	var camera: Camera3D = world.camera
	var center := camera.global_position-camera.global_basis.z*12
	if not last_cache_center.is_finite() or center.distance_to(last_cache_center)>10:
		ground_cache.clear()
		last_cache_center = center
	drops.global_position = center
	splashes.global_position = center
	var count := mini(MAX_DROPS,maxi(24,roundi(minf(rain_rate,4.5)/4.5*MAX_DROPS)))
	drops.multimesh.visible_instance_count = count
	var fall := wind_velocity*.45+Vector3(0,-10,0)
	var basis := Basis(Quaternion(Vector3.UP,fall.normalized()))
	for i in count:
		var age := fposmod(elapsed+seeds[i].y*HEIGHT/10.0,HEIGHT/10.0)
		var local := Vector3(wrapf(seeds[i].x*WIDTH+fall.x*age,-WIDTH*.5,WIDTH*.5),HEIGHT*.5-age*10,wrapf(seeds[i].z*WIDTH+fall.z*age,-WIDTH*.5,WIDTH*.5))
		var position := center+local
		rain_positions[i] = position
		var floor_y := surface_height(position)
		var above := position.y>floor_y+.25 and camera.global_position.distance_to(position)>2.0
		if previous_above[i] and not above and absf(position.y-floor_y)<1:
			impacts[splash_cursor] = {"position":Vector3(position.x,floor_y+.025,position.z),"age":0.0}
			splash_cursor = (splash_cursor+1)%MAX_SPLASHES
		previous_above[i] = above
		drops.multimesh.set_instance_transform(i,Transform3D(basis if above else Basis.IDENTITY.scaled(Vector3.ZERO),local))
	splashes.multimesh.visible_instance_count = MAX_SPLASHES
	for i in MAX_SPLASHES:
		impacts[i].age += delta
		var age: float = impacts[i].age
		var size := .4+age*3 if age<.35 else 0.0
		splashes.multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*size),impacts[i].position-center))

func _exit_tree() -> void:
	Builder.set_weather_wind(Vector2(.012,.0054),3.3)
