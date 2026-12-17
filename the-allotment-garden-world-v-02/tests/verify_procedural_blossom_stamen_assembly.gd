extends SceneTree
## Proposed fixture for issue #61 comment 7806908443. Not executed.
const Assembly := preload("res://assets/garden_art/procedural_blossom_stamen_assembly.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("verify")

func check(label: String, condition: bool) -> void:
	if not condition:
		failures += 1
		push_error(label)

func near(a: Vector3, b: Vector3) -> bool:
	return a.distance_to(b) < 0.000001

func verify() -> void:
	var size := Vector3(0.0005, 0.001, 0.0005)
	var result := Assembly.build(4, 0.001, 0.004, 0.002, 0.0002, size, 0.0)
	check("deterministic", result == Assembly.build(4, 0.001, 0.004, 0.002, 0.0002, size, 0.0))
	var rods: Array = result.get("filaments", [])
	var heads: Array = result.get("anthers", [])
	check("matching slots", rods.size() == 4 and heads.size() == 4)
	var parent := Transform3D(Basis(Vector3.UP, 0.7) * Basis.from_scale(Vector3(2, 0.5, 1.5)), Vector3(3, 4, 5))
	for i in range(mini(rods.size(), heads.size())):
		var rod: Transform3D = rods[i]
		var head: Transform3D = heads[i]
		var angle := TAU * float(i) / 4.0
		var radial := Vector3(cos(angle), sin(angle), 0)
		var base := radial * 0.001
		var tip := radial * 0.003 + Vector3.BACK * 0.004
		check("base", near(rod * Vector3(0, -0.5, 0), base))
		check("tip", near(rod * Vector3(0, 0.5, 0), tip))
		check("head join", near(head * Vector3(0, -0.5, 0), tip))
		check("world join", near((parent * head) * Vector3(0, -0.5, 0), (parent * rod) * Vector3(0, 0.5, 0)))
		check("positive determinant", rod.basis.determinant() > 0.0 and head.basis.determinant() > 0.0)
		check("rod scale", near(Vector3(rod.basis.x.length(), rod.basis.y.length(), rod.basis.z.length()), Vector3(0.0002, tip.distance_to(base), 0.0002)))
		check("head scale", near(Vector3(head.basis.x.length(), head.basis.y.length(), head.basis.z.length()), size))
	for lean in [0.0, -0.001]:
		var variant := Assembly.build(1, 0.001, 0.004, lean, 0.0002, size, TAU)
		check("allowed lean", not variant.is_empty())
		if not variant.is_empty():
			var pose: Transform3D = variant["filaments"][0]
			check("phase and lean tip", near(pose * Vector3(0, 0.5, 0), Vector3(0.001 + lean, 0, 0.004)))
	check("zero count", Assembly.build(0, 0.001, 0.004, 0, 0.0002, size, 0).is_empty())
	check("oversize count", Assembly.build(129, 0.001, 0.004, 0, 0.0002, size, 0).is_empty())
	check("negative tip radius", Assembly.build(1, 0.001, 0.004, -0.002, 0.0002, size, 0).is_empty())
	check("zero height", Assembly.build(1, 0.001, 0, 0, 0.0002, size, 0).is_empty())
	check("zero diameter", Assembly.build(1, 0.001, 0.004, 0, 0, size, 0).is_empty())
	check("zero head axis", Assembly.build(1, 0.001, 0.004, 0, 0.0002, Vector3(0, 0.001, 0.001), 0).is_empty())
	check("nonfinite phase", Assembly.build(1, 0.001, 0.004, 0, 0.0002, size, NAN).is_empty())
	check("nonfinite head", Assembly.build(1, 0.001, 0.004, 0, 0.0002, Vector3.INF, 0).is_empty())
	if failures == 0:
		print("Blossom stamen assembly candidate checks passed")
	quit(0 if failures == 0 else 1)
