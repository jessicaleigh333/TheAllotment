extends MultiMeshInstance3D
const Motion := preload("res://features/wildlife/motion.gd")
const WINGS := preload("res://features/wildlife/flight.gdshader")
const PROFILE := preload("res://features/wildlife/species.gd").STARLING
const GROUPS: int = PROFILE.group_budget
const BIRDS: int = PROFILE.group_detail
var motion := Motion.new()
var accumulator := 0.
var elapsed := 0.
var mass := false
var displayed := 0
var budget := GROUPS*BIRDS
var material := ShaderMaterial.new()

# Distant group mesh. The pointed outer wing hinges independently on each side.
func bird_mesh(count: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in count:
		st.set_uv(Vector2(float(i),1. if count > 1 else 0.))
		var nose := Vector3(0,.01,-.146)
		var tail := Vector3(0,0,.145)
		for a in [-1.,1.]:
			var shoulder := Vector3(.077*a,.012,-.055)
			var tip := Vector3(.236*a,.023,.054)
			var back := Vector3(.102*a,0,.061)
			for v in [nose,shoulder,tail,nose,tail,Vector3(0,-.047,0),shoulder,tip,back,shoulder,back,Vector3(0,0,.034)]:
				st.add_vertex(v)
	return st.commit()

func configure(big: bool, seed_value: int) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	mass = big
	var n: int = GROUPS if big else PROFILE.day_budget
	var birds := BIRDS if big else 1
	motion.start(n,seed_value)
	accumulator = 0
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = bird_mesh(birds)
	multimesh.instance_count = n
	custom_aabb = AABB(Vector3(-125,-65,-110),Vector3(250,130,220))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	material.shader = WINGS
	material_override = material
	for i in n:
		multimesh.set_instance_custom_data(i,Color(fposmod(i*.618034,1.),0,0,1))
	set_budget(budget)
	advance(0.)

func set_budget(limit: int) -> void:
	budget = maxi(0,limit)
	var each := BIRDS if mass else 1
	multimesh.visible_instance_count = mini(multimesh.instance_count,floori(float(budget)/each))
	displayed = multimesh.visible_instance_count*each

func advance(delta: float) -> void:
	elapsed += delta
	accumulator += minf(.2,delta)
	while accumulator >= Motion.STEP:
		motion.step()
		accumulator -= Motion.STEP
	var f := accumulator/Motion.STEP
	for i in multimesh.visible_instance_count:
		var heading := motion.last_velocity[i].lerp(motion.velocities[i],f).normalized()
		var basis3 := Basis.looking_at(heading,Vector3.UP).rotated(heading,motion.banks[i])
		var p := motion.previous[i].lerp(motion.points[i],f)
		multimesh.set_instance_transform(i,Transform3D(basis3,p))
	material.set_shader_parameter("seconds",elapsed)
