extends SceneTree
## Proposed regression fixture for issue #61 comment 7817400895; not executed.
const Audit := preload("res://assets/garden_art/procedural_blossom_cluster_clearance.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("verify")

func check(label: String, condition: bool) -> void:
	if not condition:
		failures += 1
		push_error(label)

func verify() -> void:
	var ids := PackedInt32Array([0,2,5])
	var centers := PackedVector3Array([Vector3.ZERO, Vector3(0.015625,0,0), Vector3(0.0625,0,0)])
	var radii := PackedFloat32Array([0.015625,0.015625,0.015625])
	var result := Audit.audit(ids,centers,radii)
	check("valid input",result["ok"])
	check("one flagged pair",result["pairs"].size()==1)
	if result["pairs"].size()==1:
		var pair: Dictionary = result["pairs"][0]
		check("stable pair identity",pair["a"]==0 and pair["b"]==2)
		check("signed gap",absf(pair["surface_gap_m"]+0.015625)<0.000001)
	var two := PackedInt32Array([0,2])
	var points := PackedVector3Array([Vector3.ZERO,Vector3(0.03125,0,0)])
	var rr := PackedFloat32Array([0.015625,0.015625])
	result = Audit.audit(two,points,rr)
	check("touching flagged",result["ok"] and result["pairs"].size()==1)
	if result["pairs"].size()==1:
		check("touch gap zero",absf(result["pairs"][0]["surface_gap_m"])<0.000001)
	points[1] = Vector3(0.0390625,0,0)
	check("separated",Audit.audit(two,points,rr)["pairs"].is_empty())
	check("clearance flags",Audit.audit(two,points,rr,0.0078125)["pairs"].size()==1)
	check("empty valid",Audit.audit(PackedInt32Array(),PackedVector3Array(),PackedFloat32Array())["ok"])
	for invalid_ids in [PackedInt32Array([0,0]),PackedInt32Array([2,0]),PackedInt32Array([-1,0]),PackedInt32Array([0])]:
		check("invalid IDs",not Audit.audit(invalid_ids,points,rr)["ok"])
	check("zero radius",not Audit.audit(two,points,PackedFloat32Array([0,0.01]))["ok"])
	check("NaN radius",not Audit.audit(two,points,PackedFloat32Array([NAN,0.01]))["ok"])
	check("negative clearance",not Audit.audit(two,points,rr,-0.01)["ok"])
	points[1] = Vector3(NAN,0,0)
	check("nonfinite center",not Audit.audit(two,points,rr)["ok"])
	var many_ids := PackedInt32Array()
	var many_centers := PackedVector3Array()
	var many_radii := PackedFloat32Array()
	for i in range(64):
		many_ids.append(i)
		many_centers.append(Vector3.ZERO)
		many_radii.append(0.015625)
	result = Audit.audit(many_ids,many_centers,many_radii)
	check("bounded all-pairs",result["ok"] and result["pairs"].size()==2016)
	many_ids.append(64)
	many_centers.append(Vector3.ZERO)
	many_radii.append(0.015625)
	check("oversized cluster",not Audit.audit(many_ids,many_centers,many_radii)["ok"])
	if failures==0:
		print("Blossom clearance candidate checks passed")
	quit(0 if failures==0 else 1)
