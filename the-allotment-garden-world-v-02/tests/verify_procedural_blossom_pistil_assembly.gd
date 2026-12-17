extends SceneTree
## Proposed fixture for issue #61 comment 7808411499. Not executed.
const Assembly := preload("res://assets/garden_art/procedural_blossom_pistil_assembly.gd")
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
	var ovary_size := Vector3(0.002, 0.004, 0.003)
	var stigma_size := Vector3(0.001, 0.002, 0.0015)
	var result := Assembly.build(ovary_size, 0.005, 0.0004, stigma_size)
	check("deterministic", result == Assembly.build(ovary_size, 0.005, 0.0004, stigma_size))
	check("three organs", result.has("ovary") and result.has("style") and result.has("stigma"))
	if failures > 0:
		quit(1)
		return
	var low := Vector3(0, -0.5, 0)
	var high := Vector3(0, 0.5, 0)
	var ovary: Transform3D = result["ovary"]
	var style: Transform3D = result["style"]
	var stigma: Transform3D = result["stigma"]
	check("ovary base", near(ovary * low, Vector3.ZERO))
	check("ovary tip", near(ovary * high, Vector3(0, 0, 0.004)))
	check("style base", near(style * low, ovary * high))
	check("style tip", near(style * high, Vector3(0, 0, 0.009)))
	check("stigma base", near(stigma * low, style * high))
	check("stigma tip", near(stigma * high, Vector3(0, 0, 0.011)))
	var parent := Transform3D(Basis(Vector3.UP, 0.7) * Basis.from_scale(Vector3(2, 0.5, 1.5)), Vector3(3, 4, 5))
	check("world lower joint", near((parent * ovary) * high, (parent * style) * low))
	check("world upper joint", near((parent * style) * high, (parent * stigma) * low))
	var sizes := [ovary_size, Vector3(0.0004, 0.005, 0.0004), stigma_size]
	var poses: Array[Transform3D] = [ovary, style, stigma]
	for i in range(poses.size()):
		var b := poses[i].basis
		check("positive determinant", b.determinant() > 0.0)
		check("axis scale", near(Vector3(b.x.length(), b.y.length(), b.z.length()), sizes[i]))
	for bad in [0.0, -0.001, NAN, INF, 1.1]:
		for axis in range(3):
			var o := ovary_size
			o[axis] = bad
			check("invalid ovary axis", Assembly.build(o, 0.005, 0.0004, stigma_size).is_empty())
			var s := stigma_size
			s[axis] = bad
			check("invalid stigma axis", Assembly.build(ovary_size, 0.005, 0.0004, s).is_empty())
		check("invalid length", Assembly.build(ovary_size, bad, 0.0004, stigma_size).is_empty())
		check("invalid diameter", Assembly.build(ovary_size, 0.005, bad, stigma_size).is_empty())
	if failures == 0:
		print("Blossom pistil assembly candidate checks passed")
	quit(0 if failures == 0 else 1)
