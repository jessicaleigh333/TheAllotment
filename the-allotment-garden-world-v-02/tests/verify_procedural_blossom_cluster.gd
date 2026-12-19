extends SceneTree
## Proposed regression fixture for issue #61 comment 7815563007; not executed.
const Cluster := preload("res://assets/garden_art/procedural_blossom_cluster.gd")
const Pedicel := preload("res://assets/garden_art/procedural_blossom_pedicel.gd")
const DEPTH := 0.007
var failures := 0

func _initialize() -> void:
	call_deferred("verify")

func check(label: String, condition: bool) -> void:
	if not condition:
		failures += 1
		push_error(label)

func verify() -> void:
	var full := Cluster.build(4,0.001,0.012,0.018,0.0)
	check("four slots", full.size() == 4)
	if full.size() != 4:
		quit(1)
		return
	check("first base", Vector3(0.001,0,0).distance_to(full[0]["p0"]) < 0.000001)
	check("first control 1", Vector3(0.001,0.0054,0).distance_to(full[0]["p1"]) < 0.000001)
	check("first control 2", Vector3(0.0112,0.0135,0).distance_to(full[0]["p2"]) < 0.000001)
	check("first tip", Vector3(0.013,0.018,0).distance_to(full[0]["p3"]) < 0.000001)
	var half := Cluster.visible_slots(full,2)
	var quarter := Cluster.visible_slots(full,4)
	check("subset count", half.size()==2 and quarter.size()==1)
	if half.size()==2 and quarter.size()==1:
		check("stable slots", half[0]==full[0] and half[1]==full[2] and quarter[0]==full[0])
		half[0]["slot"] = 99
		check("subset cannot mutate original", full[0]["slot"] == 0)
	var parent := Transform3D(Basis(Vector3.UP,0.7),Vector3(1,2,3))
	for count in [1,4,7,64]:
		for phase in [0.0,0.7,-2.0]:
			var rows := Cluster.build(count,0.001,0.012,0.018,phase)
			check("slot count", rows.size()==count)
			for i in range(rows.size()):
				var row := rows[i]
				var start: Vector3 = row["p0"]
				var tip: Vector3 = row["p3"]
				var second: Vector3 = row["p2"]
				check("stable identity", row["slot"]==i)
				check("base and tip height", absf(start.y)<0.000001 and absf(tip.y-0.018)<0.000001)
				var path := Pedicel.build(start,row["p1"],second,tip,DEPTH,row["roll_hint"],8)
				check("valid pedicel", not path.is_empty())
				if path.is_empty():
					continue
				var pose: Transform3D = path["flower_pose"]
				var bottom := Vector3(0,0,-DEPTH)
				check("cup meets stalk", (pose*bottom).distance_to(tip)<0.000001)
				check("parent composition", ((parent*pose)*bottom).distance_to(parent*tip)<0.00001)
				check("terminal direction", pose.basis.z.distance_to((tip-second).normalized())<0.00001)
	check("zero count", Cluster.build(0,0.001,0.012,0.018,0.0).is_empty())
	check("oversized count", Cluster.build(65,0.001,0.012,0.018,0.0).is_empty())
	check("invalid radius", Cluster.build(4,0.0,0.012,0.018,0.0).is_empty())
	check("invalid rise", Cluster.build(4,0.001,0.012,-0.018,0.0).is_empty())
	check("nonfinite phase", Cluster.build(4,0.001,0.012,0.018,NAN).is_empty())
	check("invalid stride", Cluster.visible_slots(full,0).is_empty())
	if failures==0:
		print("Blossom cluster candidate checks passed")
	quit(0 if failures==0 else 1)
