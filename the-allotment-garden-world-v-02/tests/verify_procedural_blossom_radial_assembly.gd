extends SceneTree
## Proposed regression fixture for issue #61 comment 7805360272. Not executed.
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
	return a.distance_to(b) < 0.000001

func verify() -> void:
	var generated := Petal.build(0.015, 0.010, 0.001, 0.08)
	check("mesh built", not generated.is_empty())
	var attachment: Vector3 = generated.get("attachment_local", Vector3(0, -0.00795, 0))
	check("actual attachment", near(attachment, Vector3(0, -0.00795, 0)))
	var poses := Assembly.build(5, 0.002, 0.0, 0.0, attachment)
	check("five stable slots", poses.size() == 5)
	var repeat := Assembly.build(5, 0.002, 0.0, 0.0, attachment)
	check("determinism", poses == repeat)
	var parent := Transform3D(Basis(Vector3.UP, 0.7) * Basis.from_scale(Vector3(2.0, 0.5, 1.5)), Vector3(3, 4, 5))
	for i in range(poses.size()):
		var pose := poses[i]
		var angle := TAU * float(i) / 5.0
		var radial := Vector3(cos(angle), sin(angle), 0.0)
		var expected := radial * 0.002
		check("base radius and angle", near(pose * attachment, expected))
		check("petal points outward", near(pose.basis.y, radial))
		check("front normal", near(pose.basis.z, Vector3.BACK))
		check("right-handed", absf(pose.basis.determinant() - 1.0) < 0.000001)
		check("orthogonal", absf(pose.basis.x.dot(pose.basis.y)) < 0.000001 and absf(pose.basis.x.dot(pose.basis.z)) < 0.000001 and absf(pose.basis.y.dot(pose.basis.z)) < 0.000001)
		check("unit axes", absf(pose.basis.x.length() - 1.0) < 0.000001 and absf(pose.basis.y.length() - 1.0) < 0.000001 and absf(pose.basis.z.length() - 1.0) < 0.000001)
		var world := parent * pose
		check("world base", near(world * attachment, parent * expected))
		check("world center", near(world.origin, parent * pose.origin))
		check("center distinct from base", world.origin.distance_to(world * attachment) > 0.001)
	var lifted := Assembly.build(1, 0.002, 0.0, PI / 6.0, attachment)
	check("lift count", lifted.size() == 1)
	if lifted.size() == 1:
		check("lift", absf(lifted[0].basis.y.z - 0.5) < 0.000001 and absf(lifted[0].basis.z.z - cos(PI / 6.0)) < 0.000001)
		check("lift preserves base", near(lifted[0] * attachment, Vector3(0.002, 0, 0)))
	var closed := Assembly.build(1, 0.0, -TAU, -PI / 2.0, attachment)
	check("zero radius allowed", closed.size() == 1)
	if closed.size() == 1:
		check("zero radius base", near(closed[0] * attachment, Vector3.ZERO))
		check("negative lift", near(closed[0].basis.y, Vector3.FORWARD))
	check("zero count rejected", Assembly.build(0, 0.0, 0.0, 0.0, attachment).is_empty())
	check("oversize count rejected", Assembly.build(65, 0.0, 0.0, 0.0, attachment).is_empty())
	check("negative radius rejected", Assembly.build(1, -1.0, 0.0, 0.0, attachment).is_empty())
	check("nonfinite phase rejected", Assembly.build(1, 0.0, INF, 0.0, attachment).is_empty())
	check("nonfinite radius rejected", Assembly.build(1, NAN, 0.0, 0.0, attachment).is_empty())
	check("excess lift rejected", Assembly.build(1, 0.0, 0.0, PI, attachment).is_empty())
	check("nonfinite anchor rejected", Assembly.build(1, 0.0, 0.0, 0.0, Vector3.INF).is_empty())
	if failures == 0:
		print("Radial blossom assembly candidate checks passed")
	quit(0 if failures == 0 else 1)
