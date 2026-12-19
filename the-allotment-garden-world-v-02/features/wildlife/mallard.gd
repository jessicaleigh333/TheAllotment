extends Node3D
## Local +X points towards the bill. Metres, origin on the waterline.
var neck := Node3D.new()
var body := Node3D.new()
var ripples: Array[MeshInstance3D] = []
var drake := false

func part(parent: Node3D, pos: Vector3, radii: Vector3, tint: String, angle := 0.0) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radial_segments = 20
	sphere.rings = 10
	sphere.radius = 1
	sphere.height = 2
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(tint)
	mat.roughness = .68
	sphere.material = mat
	node.mesh = sphere
	node.position = pos
	node.scale = radii
	node.rotation.z = angle
	parent.add_child(node)
	return node

func build(male: bool) -> void:
	drake = male
	add_child(body)
	body.add_child(neck)
	neck.position = Vector3(.132,.086,0)
	var chest := "763c27" if male else "86532c"
	var cap := "124337" if male else "976438"
	part(body,Vector3(0,.047,0),Vector3(.222,.094,.104),"b9afa0" if male else "865a33")
	part(body,Vector3(.128,.07,0),Vector3(.096,.086,.092),chest)
	part(body,Vector3(-.182,.087,0),Vector3(.105,.039,.071),"252223" if male else "4c311e",-.26)
	part(body,Vector3(-.244,.11,0),Vector3(.071,.014,.052),"ded6bd",-.26)
	part(neck,Vector3(.012,.047,0),Vector3(.058,.087,.055),chest,-.24)
	part(neck,Vector3(.021,.085,0),Vector3(.054,.018,.052),"fff3d5" if male else "a57843",-.2)
	part(neck,Vector3(.027,.115,0),Vector3(.052,.07,.051),cap,-.18)
	part(neck,Vector3(.05,.166,0),Vector3(.075,.065,.061),cap)
	part(neck,Vector3(.061,.191,0),Vector3(.059,.043,.052),"102e2a" if male else "593622")
	part(neck,Vector3(.143,.148,0),Vector3(.068,.016,.028),"e4ae27" if male else "ba6f32",-.14)
	part(neck,Vector3(.204,.139,0),Vector3(.009,.008,.016),"42382e")
	for a in [-1,1]:
		if not male:
			part(neck,Vector3(.062,.161,.054*a),Vector3(.056,.008,.008),"42291c",-.15)
		part(neck,Vector3(.084,.173,.054*a),Vector3.ONE*.008,"120f0c")
		part(neck,Vector3(.087,.177,.06*a),Vector3.ONE*.002,"fffbe2")
		part(body,Vector3(-.055,.099,.063*a),Vector3(.16,.048,.044),"736558" if male else "5f3b24",-.06)
		for i in 6:
			part(body,Vector3(.054-i*.026,.112,.097*a),Vector3(.043,.014,.008),"948778" if male else "bf9154",.38)
		for stripe in [-1,0,1]:
			part(body,Vector3(-.11,.082+.012*stripe,.101*a),Vector3(.064,.007,.005),"334891" if stripe == 0 else "ebdfc8",.08)
	for i in 3:
		var ring := MeshInstance3D.new()
		var mesh := TorusMesh.new()
		mesh.inner_radius = .982
		mesh.outer_radius = 1.0
		mesh.rings = 48
		mesh.ring_segments = 4
		var water := StandardMaterial3D.new()
		water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		water.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mesh.material = water
		ring.mesh = mesh
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ring)
		ripples.append(ring)

func swim(t: float, rest: bool) -> void:
	body.position.y = .004*sin(3.1*t)
	body.rotation.x = .038*sin(t*2.3)
	var dip := smoothstep(.88,.998,sin(t*.81))
	neck.rotation.z = -.12-1.1*dip
	neck.rotation.y = 2.45 if rest else .32*sin(t*1.4)
	for i in 3:
		var f := fposmod(t*.49+i/3.0,1.)
		var r := .12+f*.49
		var ring := ripples[i]
		ring.position = Vector3(-f*.55,.014+i*.0006,0)
		ring.scale = Vector3(r*1.22,.08,r)
		ring.mesh.material.albedo_color = Color(.86,.96,1.,.28*sin(f*PI))
