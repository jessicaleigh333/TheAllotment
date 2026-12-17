extends SceneTree
## Proposed headless fixture for issue #61 comment 7812026690. Not executed.
const Sepal := preload("res://assets/garden_art/procedural_blossom_sepal.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("verify")

func check(label: String, condition: bool) -> void:
	if not condition:
		failures += 1
		push_error(label)

func check_mesh(teeth: int, depth: float, bend: float) -> void:
	var mesh := Sepal.build(0.0045, 0.00035, 0.0007, depth, teeth, bend)
	check("mesh exists", mesh != null)
	if mesh == null:
		return
	var arrays := mesh.surface_get_arrays(0)
	var vs: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var ns: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var ix: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var steps := 8 if teeth == 0 else 4 * teeth
	check("vertex count", vs.size() == 3 * steps + 1)
	check("triangle count", ix.size() == (4 * steps - 2) * 3)
	check("attributes", ns.size() == vs.size() and uv.size() == vs.size())
	if vs.size() != 3 * steps + 1:
		return
	check("tip", vs[-1].distance_to(Vector3(0.0, 0.0045, bend)) < 0.00000001)
	for n in ns:
		check("unit front normal", n.is_finite() and n.z > 0.0 and absf(n.length() - 1.0) < 0.002)
	for i in range(steps):
		var t := float(i) / steps
		var taper := sin(PI * t)
		var w := 0.00035 * (1.0 - t) + 0.0007 * taper
		var left := w + (depth * taper if teeth > 0 and i % 4 == 3 else 0.0)
		var right := w + (depth * taper if teeth > 0 and i % 4 == 1 else 0.0)
		check("left width", absf(vs[3*i].x + left) < 0.00000001)
		check("right width", absf(vs[3*i+2].x - right) < 0.00000001)
		check("center row", absf(vs[3*i+1].x) < 0.00000001)
	for i in range(0, ix.size(), 3):
		if ix[i] < 0 or ix[i+1] < 0 or ix[i+2] < 0 or ix[i] >= vs.size() or ix[i+1] >= vs.size() or ix[i+2] >= vs.size():
			check("index range", false)
			continue
		var a := vs[ix[i]]
		var b := vs[ix[i+1]]
		var c := vs[ix[i+2]]
		check("clockwise nondegenerate", (c-a).cross(b-a).z > 0.0)

func verify() -> void:
	for teeth in [0, 1, 4, 32]:
		for bend in [-0.0004, 0.0, 0.0004]:
			check_mesh(teeth, 0.00012, bend)
	check("zero tooth depth", Sepal.build(0.0045,0.00035,0.0007,0.0,4,0.0) != null)
	check("negative length", Sepal.build(-1.0,0.001,0.001,0.0,1,0.0) == null)
	check("nonfinite input", Sepal.build(NAN,0.001,0.001,0.0,1,0.0) == null)
	check("excess depth", Sepal.build(0.0045,0.001,0.001,0.002,1,0.0) == null)
	check("excess teeth", Sepal.build(0.0045,0.001,0.001,0.0,33,0.0) == null)
	check("excess bend", Sepal.build(0.0045,0.001,0.001,0.0,1,0.005) == null)
	for flare in [0.0, PI/2.0, PI]:
		var poses := Sepal.ring_poses(5,0.003,flare,0.3,-0.0001)
		check("five poses", poses.size() == 5)
		for pose in poses:
			var radial := Vector3(pose.origin.x,pose.origin.y,0.0).normalized()
			check("base on lip", absf(Vector2(pose.origin.x,pose.origin.y).length()-0.003) < 0.00000001 and absf(pose.origin.z+0.0001) < 0.00000001)
			check("positive frame", absf(pose.basis.determinant()-1.0) < 0.00001)
			check("flare direction", pose.basis.y.distance_to(radial*sin(flare)-Vector3.BACK*cos(flare)) < 0.00001)
			var parent := Transform3D(Basis(Vector3.UP, 0.7),Vector3(1.0,2.0,3.0))
			check("parent composition", (parent*pose).origin.distance_to(parent*pose.origin) < 0.00001)
	check("invalid count", Sepal.ring_poses(0,0.003,0.0,0.0,0.0).is_empty())
	check("invalid angle", Sepal.ring_poses(5,0.003,-1.0,0.0,0.0).is_empty())
	check("invalid phase", Sepal.ring_poses(5,0.003,0.0,INF,0.0).is_empty())
	if failures == 0:
		print("Sepal mesh and calyx pose candidate checks passed")
	quit(0 if failures == 0 else 1)
