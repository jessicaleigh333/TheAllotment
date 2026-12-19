extends SceneTree
## Proposed fixture for #61 comment 7841068046. Not executed.
const Bend := preload("res://assets/garden_art/procedural_blossom_petal_bend.gd")
const Petal := preload("res://assets/garden_art/procedural_blossom_petal_mesh.gd")
const Validator := preload("res://assets/garden_art/procedural_mesh_validator.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("verify")

func check(label: String, condition: bool) -> void:
	if not condition:
		failures += 1
		push_error(label)

func near(a: Vector3, b: Vector3, tolerance: float = 1e-7) -> bool:
	return a.distance_to(b) <= tolerance

func verify() -> void:
	var length_m := 0.014
	var base := Vector3(0,-0.00742,0)
	var v := PackedVector3Array([base,base+Vector3(0,length_m,0),base+Vector3(0.003,0.007,0),base+Vector3(0,0.007,0.001)])
	var n := PackedVector3Array([Vector3.BACK,Vector3.BACK,Vector3.BACK,Vector3.BACK])
	var original_v := v.duplicate()
	var original_n := n.duplicate()
	for u in [0.0,0.5,1.0,0.25,0.75,0.5]:
		var r := Bend.bend(v,n,base,length_m,u,PI/2.0)
		check("valid phase",r.get("ok") == true)
		if r.get("ok") != true:
			continue
		check("base fixed",near(r.vertices[0],base))
		var a: float = PI/2.0*(1.0-u*u*(3.0-2.0*u))
		if a == 0.0:
			check("exact open",r.vertices == original_v and r.normals == original_n)
		else:
			check("analytic tip",near(r.vertices[1],base+Vector3(0,length_m*sin(a)/a,length_m*(1.0-cos(a))/a)))
			check("analytic tip normal",near(r.normals[1],Vector3(0,-sin(a),cos(a))))
	var first := Bend.bend(v,n,base,length_m,0.25,PI/2.0)
	Bend.bend(v,n,base,length_m,0.9,-PI/2.0)
	check("history independent",first == Bend.bend(v,n,base,length_m,0.25,PI/2.0))
	check("immutable rest",v == original_v and n == original_n)
	var neg := Bend.bend(v,n,base,length_m,0.0,-PI/2.0)
	check("negative bend",neg.get("ok") == true and near(neg.vertices[1],base+Vector3(0,length_m*2.0/PI,-length_m*2.0/PI)))
	var zero := Bend.bend(v,n,base,length_m,0.3,0.0)
	check("zero bend",zero.get("ok") == true and zero.vertices == original_v and zero.normals == original_n)
	var tiny := Bend.bend(v,n,base,length_m,0.0,1e-9)
	check("tiny bend",tiny.get("ok") == true and near(tiny.vertices[1],v[1]))
	for bad in [NAN,INF,-0.1,1.1]:
		check("invalid progress",Bend.bend(v,n,base,length_m,bad,0.5).get("ok") == false)
	check("empty arrays",Bend.bend(PackedVector3Array(),PackedVector3Array(),base,length_m,0.0,0.5).get("ok") == false)
	check("bad count",Bend.bend(v,PackedVector3Array(),base,length_m,0.0,0.5).get("ok") == false)
	check("bad normal",Bend.bend(PackedVector3Array([base]),PackedVector3Array([Vector3.ZERO]),base,length_m,0.0,0.5).get("ok") == false)
	check("fold risk",Bend.bend(PackedVector3Array([base+Vector3(0,0.007,0.010)]),PackedVector3Array([Vector3.BACK]),base,length_m,0.0,PI/2.0).get("ok") == false)
	# Independent finite difference of two tangents at an oblique normal.
	var p := base+Vector3(0.001,0.007,0.001)
	var normal := Vector3(1,2,3).normalized()
	var t := normal.cross(Vector3.RIGHT).normalized()
	var b := normal.cross(t).normalized()
	var h := 0.00001
	var points := PackedVector3Array([p,p+t*h,p-t*h,p+b*h,p-b*h])
	var norms := PackedVector3Array([normal,normal,normal,normal,normal])
	var sample := Bend.bend(points,norms,base,length_m,0.0,PI/3.0)
	check("oblique sample",sample.get("ok") == true)
	if sample.get("ok") == true:
		var sv: PackedVector3Array = sample.vertices
		var measured := (sv[1]-sv[2]).cross(sv[3]-sv[4]).normalized()
		check("inverse transpose agrees with finite difference",near(measured,sample.normals[0],0.001))
	# Existing coarse petal can exercise the contract, not prove visual quality.
	var petal := Petal.build(length_m,0.010,0.001,0.08)
	check("existing petal built",not petal.is_empty())
	if not petal.is_empty():
		var arrays: Array = petal.mesh.surface_get_arrays(0)
		var bent := Bend.bend(arrays[Mesh.ARRAY_VERTEX],arrays[Mesh.ARRAY_NORMAL],petal.attachment_local,length_m,0.0,PI/3.0)
		check("existing petal bends",bent.get("ok") == true)
		if bent.get("ok") == true:
			arrays[Mesh.ARRAY_VERTEX] = bent.vertices
			arrays[Mesh.ARRAY_NORMAL] = bent.normals
			check("mesh arrays pass existing health gate",Validator.validate_surface(arrays,10.0).is_empty())
	if failures == 0:
		print("Petal bend candidate checks passed")
	quit(0 if failures == 0 else 1)
