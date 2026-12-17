extends SceneTree
## Issue #61 comment 7819194320. Proposed regression fixture; not executed.
const Enclosure := preload("res://assets/garden_art/procedural_blossom_flower_enclosure.gd")
const Audit := preload("res://assets/garden_art/procedural_blossom_cluster_clearance.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("verify")

func check(label: String, condition: bool) -> void:
	if not condition:
		failures += 1
		push_error(label)

func check_enclosure(label: String, boxes: Array[AABB], poses: Array[Transform3D]) -> Dictionary:
	var result := Enclosure.build(boxes, poses)
	check(label + " valid", result["ok"])
	if not result["ok"]:
		return result
	var center: Vector3 = result["center"]
	var radius: float = result["radius"]
	for i in range(boxes.size()):
		# Independently enumerate corners without get_endpoint().
		for x in [0.0, 1.0]:
			for y in [0.0, 1.0]:
				for z in [0.0, 1.0]:
					var p: Vector3 = poses[i] * (boxes[i].position + boxes[i].size * Vector3(x,y,z))
					check(label + " contains corner", center.distance_to(p) <= radius)
	return result

func verify() -> void:
	var box := AABB(Vector3(-0.01,-0.02,-0.03),Vector3(0.02,0.04,0.06))
	var boxes: Array[AABB] = [box]
	var poses: Array[Transform3D] = [Transform3D.IDENTITY]
	var result := check_enclosure("identity", boxes, poses)
	if result["ok"]:
		check("identity center", result["center"].is_equal_approx(Vector3.ZERO))
		check("identity radius", absf(result["radius"] - sqrt(0.0014) - 0.00001) < 0.000001)
	var rotation := Basis(Vector3.UP, PI/2.0)
	var scale_basis := Basis.from_scale(Vector3(2.0,0.5,1.0))
	poses[0] = Transform3D(rotation * scale_basis, Vector3(0.125,0,0))
	result = check_enclosure("rotated nonuniform scale", boxes, poses)
	if result["ok"]:
		check("scaled center", result["center"].is_equal_approx(Vector3(0.125,0,0)))
		check("scaled radius", absf(result["radius"] - sqrt(0.0014) - 0.00001) < 0.000001)
	boxes.append(box)
	poses.append(Transform3D(Basis.IDENTITY, Vector3(0.15,0,0)))
	result = check_enclosure("two components", boxes, poses)
	boxes.reverse()
	poses.reverse()
	var reversed := check_enclosure("permuted", boxes, poses)
	if result["ok"] and reversed["ok"]:
		check("order independent center", result["center"].is_equal_approx(reversed["center"]))
		check("order independent radius", is_equal_approx(result["radius"], reversed["radius"]))
		var centers := PackedVector3Array([result["center"], result["center"] + Vector3(0.001,0,0)])
		var radii := PackedFloat32Array([result["radius"], result["radius"]])
		var audit := Audit.audit(PackedInt32Array([0,1]), centers, radii)
		check("compatible with cluster audit", audit["ok"] and audit["pairs"].size() == 1)
	var single: Array[Transform3D] = [Transform3D.IDENTITY]
	var point: Array[AABB] = [AABB(Vector3.ZERO,Vector3.ZERO)]
	result = check_enclosure("point",point,single)
	if result["ok"]:
		check("point positive radius", result["radius"] > 0.0)
	var empty: Array[AABB] = []
	check("empty invalid", not Enclosure.build(empty,single)["ok"])
	check("length mismatch", not Enclosure.build(boxes,single)["ok"])
	var bad: Array[AABB] = [AABB(Vector3.ZERO,Vector3(-1,1,1))]
	check("negative size", not Enclosure.build(bad,single)["ok"])
	bad[0] = AABB(Vector3(NAN,0,0),Vector3.ONE)
	check("nonfinite box", not Enclosure.build(bad,single)["ok"])
	bad[0] = AABB(Vector3.ZERO,Vector3(3,3,3))
	check("too large radius", not Enclosure.build(bad,single)["ok"])
	bad[0] = box
	single[0] = Transform3D(Basis.IDENTITY,Vector3(11,0,0))
	check("outside metric frame", not Enclosure.build(bad,single)["ok"])
	single[0] = Transform3D(Basis.IDENTITY,Vector3(NAN,0,0))
	check("nonfinite pose", not Enclosure.build(bad,single)["ok"])
	var many: Array[AABB] = []
	var many_poses: Array[Transform3D] = []
	for i in range(513):
		many.append(box)
		many_poses.append(Transform3D.IDENTITY)
	check("component budget", not Enclosure.build(many,many_poses)["ok"])
	if failures == 0:
		print("Flower enclosure candidate checks passed")
	quit(0 if failures == 0 else 1)
