extends SceneTree
## Proposed regression fixture for issue #61 comment 7839717098; unexecuted.
const Opening := preload("res://assets/garden_art/procedural_blossom_opening_pose.gd")
const Assembly := preload("res://assets/garden_art/procedural_blossom_radial_assembly.gd")
const Petal := preload("res://assets/garden_art/procedural_blossom_petal_mesh.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("verify")

func check(label: String, condition: bool) -> void:
	if not condition:
		failures += 1
		push_error(label)

func near(a: Vector3, b: Vector3) -> bool:
	return a.distance_to(b) <= 1e-7

func verify() -> void:
	var hinge := Vector3(0.002,0,0)
	var point := hinge + Vector3(0.003,0,0)
	var rest := Transform3D.IDENTITY
	for u in [0.0,0.5,1.0,0.25,0.75,0.5]:
		var r := Opening.pose(rest,hinge,Vector3.FORWARD,u,PI/2.0)
		check("valid phase",r.get("ok") == true)
		if r.get("ok") != true:
			continue
		var pose: Transform3D = r.pose
		check("fixed hinge",near(pose*hinge,hinge))
		check("fixed hinge axis",near(pose*(hinge+Vector3.FORWARD*0.003),hinge+Vector3.FORWARD*0.003))
		var a: float = (PI/2.0)*(1.0-u*u*(3.0-2.0*u))
		check("analytic position",near(pose*point,hinge+Vector3(cos(a)*0.003,-sin(a)*0.003,0)))
		if u == 1.0:
			check("exact rest",pose == rest)
	var first := Opening.pose(rest,hinge,Vector3.FORWARD,0.3,PI/2.0)
	Opening.pose(rest,hinge,Vector3.FORWARD,0.9,PI/2.0)
	check("history independent",first == Opening.pose(rest,hinge,Vector3.FORWARD,0.3,PI/2.0))
	var negative := Opening.pose(rest,hinge,Vector3.FORWARD,0.0,-PI/2.0)
	check("negative angle",negative.get("ok") == true and near(negative.pose*point,hinge+Vector3(0,0.003,0)))
	var zero := Opening.pose(rest,hinge,Vector3.FORWARD,0.3,0.0)
	check("zero angle",zero.get("ok") == true and zero.pose == rest)
	var scaled := Transform3D(Basis(Vector3.UP,0.7)*Basis.from_scale(Vector3(2.0,0.5,1.5)),Vector3(0.04,0.03,0.02))
	var s := Opening.pose(scaled,hinge,Vector3.FORWARD,0.2,PI/3.0)
	check("scaled pose accepted",s.get("ok") == true)
	if s.get("ok") == true:
		var st: Transform3D = s.pose
		check("scaled hinge fixed",near(st*hinge,scaled*hinge))
		check("scaled axis fixed",near(st*(hinge+Vector3.FORWARD*0.003),scaled*(hinge+Vector3.FORWARD*0.003)))
		check("scaled distance preserved",absf((st*point).distance_to(st*hinge)-(scaled*point).distance_to(scaled*hinge)) <= 1e-7)
	for bad in [NAN,INF,-0.1,1.1]:
		check("invalid phase rejected",Opening.pose(rest,hinge,Vector3.FORWARD,bad,0.5).get("ok") == false)
	check("zero axis rejected",Opening.pose(rest,hinge,Vector3.ZERO,0.5,0.5).get("ok") == false)
	check("invalid angle rejected",Opening.pose(rest,hinge,Vector3.RIGHT,0.5,4.0).get("ok") == false)
	for scale in [Vector3(0,1,1),Vector3(-1,1,1)]:
		check("invalid basis rejected",Opening.pose(Transform3D(Basis.from_scale(scale),Vector3.ZERO),hinge,Vector3.RIGHT,0.5,0.5).get("ok") == false)
	# Real proposed mesh and radial assembly integration, no scene writes.
	var petal := Petal.build(0.015,0.010,0.001,0.08)
	check("petal mesh built",not petal.is_empty())
	if not petal.is_empty():
		var base: Vector3 = petal.attachment_local
		var poses := Assembly.build(5,0.002,0.0,0.0,base)
		check("five petals",poses.size() == 5)
		for open_pose in poses:
			var result := Opening.pose(open_pose,base,Vector3.RIGHT,0.0,PI/3.0)
			check("radial opening pose valid",result.get("ok") == true)
			if result.get("ok") == true:
				var closed: Transform3D = result.pose
				check("radial attachment fixed",near(closed*base,open_pose*base))
				check("tip rises in floral +Z",closed.basis.y.z > 0.8)
	if failures == 0:
		print("Petal opening candidate checks passed")
	quit(0 if failures == 0 else 1)
