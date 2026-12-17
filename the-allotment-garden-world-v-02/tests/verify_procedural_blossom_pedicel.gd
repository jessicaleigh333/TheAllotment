extends SceneTree
## Proposed regression fixture for issue #61 comment 7813808145. Not executed.
const Pedicel := preload("res://assets/garden_art/procedural_blossom_pedicel.gd")
const Cup := preload("res://assets/garden_art/procedural_blossom_floral_cup.gd")
const P0 := Vector3.ZERO
const P1 := Vector3(0.0,0.005,0.0)
const P2 := Vector3(0.005,0.015,0.0)
const P3 := Vector3(0.010,0.020,0.0)
const DEPTH := 0.007
var failures := 0

func _initialize() -> void:
	call_deferred("verify")

func check(label: String, condition: bool) -> void:
	if not condition:
		failures += 1
		push_error(label)

func verify() -> void:
	var coarse := Pedicel.build(P0,P1,P2,P3,DEPTH,Vector3.BACK,8)
	var fine := Pedicel.build(P0,P1,P2,P3,DEPTH,Vector3.BACK,128)
	check("valid paths", not coarse.is_empty() and not fine.is_empty())
	if coarse.is_empty() or fine.is_empty():
		quit(1)
		return
	var points: PackedVector3Array = coarse["centerline"]
	var pose: Transform3D = coarse["flower_pose"]
	var fine_pose: Transform3D = fine["flower_pose"]
	check("sample count and endpoints", points.size() == 9 and points[0] == P0 and points[-1] == P3)
	for i in range(1,points.size()):
		check("positive progression", (points[i]-points[i-1]).dot(P3-P0) > 0.0)
		check("finite point", points[i].is_finite())
	check("positive unit determinant", absf(pose.basis.determinant()-1.0) < 0.00001)
	check("terminal axis", pose.basis.z.distance_to((P3-P2).normalized()) < 0.00001)
	check("authored roll", pose.basis.x.distance_to(Vector3.BACK) < 0.00001)
	var bottom := Vector3(0.0,0.0,-DEPTH)
	check("cup bottom socket", (pose*bottom).distance_to(P3) < 0.00000001)
	check("lip center", pose.origin.distance_to(P3+pose.basis.z*DEPTH) < 0.00000001)
	check("LOD stable pose", pose.is_equal_approx(fine_pose))
	var parent := Transform3D(Basis(Vector3.UP,0.7).scaled(Vector3(1.5,0.8,1.2)),Vector3(1.0,2.0,3.0))
	check("same parent for stem and cup", ((parent*pose)*bottom).distance_to(parent*P3) < 0.00001)
	var cup := Cup.build(0.002,0.003,DEPTH,0.0004,0.0006,16)
	check("cup candidate exists", cup != null)
	if cup != null:
		var vertices: PackedVector3Array = cup.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var found_bottom := false
		for v in vertices:
			if v.distance_to(bottom) < 0.00000001:
				found_bottom = true
				check("actual cup base vertex at stem tip", (pose*v).distance_to(P3) < 0.00000001)
		check("actual base center found", found_bottom)
	check("zero chord", Pedicel.build(P0,P1,P2,P0,DEPTH,Vector3.BACK,8).is_empty())
	check("backward edge", Pedicel.build(P0,-P1,P2,P3,DEPTH,Vector3.BACK,8).is_empty())
	check("parallel hint", Pedicel.build(P0,P1,P2,P3,DEPTH,P3-P2,8).is_empty())
	check("invalid segment count", Pedicel.build(P0,P1,P2,P3,DEPTH,Vector3.BACK,1).is_empty())
	check("invalid depth", Pedicel.build(P0,P1,P2,P3,-DEPTH,Vector3.BACK,8).is_empty())
	check("nonfinite control", Pedicel.build(P0,Vector3(NAN,0.0,0.0),P2,P3,DEPTH,Vector3.BACK,8).is_empty())
	if failures == 0:
		print("Pedicel socket candidate checks passed")
	quit(0 if failures == 0 else 1)
