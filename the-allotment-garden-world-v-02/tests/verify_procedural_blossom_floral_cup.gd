extends SceneTree
## Proposed headless fixture for #61 comment 7810128175; not executed.
const Cup := preload("res://assets/garden_art/procedural_blossom_floral_cup.gd")
const Validator := preload("res://assets/garden_art/procedural_mesh_validator.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("verify")

func check(label: String, condition: bool) -> void:
	if not condition:
		failures += 1
		push_error(label)

func verify() -> void:
	# Synthetic dimensions only: widening, cylindrical and narrowing cup.
	for lip in [0.003, 0.002, 0.0015]:
		for sides in [8, 16, 32, 128]:
			var mesh := Cup.build(0.002, lip, 0.007, 0.0004, 0.0006, sides)
			check("valid cup", mesh != null)
			if mesh == null:
				continue
			check("one surface", mesh.get_surface_count() == 1)
			if mesh.get_surface_count() != 1:
				continue
			var arrays := mesh.surface_get_arrays(0)
			var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var n: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			var ix: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
			var stride: int = sides + 1
			var count: int = 8 * sides + 10
			check("array sizes", v.size() == count and n.size() == count and uv.size() == count and ix.size() == 24 * sides)
			if v.size() != count or n.size() != count or uv.size() != count or ix.size() != 24 * sides:
				continue
			check("existing validator", Validator.validate(mesh, 2.0).is_empty())
			var bounds := mesh.get_aabb()
			check("depth", absf(bounds.position.z + 0.007) < 0.000001 and absf(bounds.size.z - 0.007) < 0.000001)
			check("outer diameter", absf(bounds.size.x - 2.0 * maxf(lip, 0.002)) < 0.000001)
			check("floor center", absf(v[7*stride+1].z + 0.0064) < 0.000001)
			check("lip radii", absf(v[stride].x - lip) < 0.000001 and absf(v[3*stride].x - (lip-0.0004)) < 0.000001)
			for row in range(6):
				check("closed angular seam", v[row*stride].is_equal_approx(v[row*stride+sides]))
			for k in range(0, ix.size(), 3):
				var a := ix[k]
				var b := ix[k+1]
				var c := ix[k+2]
				if a < 0 or a >= count or b < 0 or b >= count or c < 0 or c >= count:
					check("index bounds", false)
					continue
				var front := (v[c]-v[a]).cross(v[b]-v[a])
				check("clockwise nondegenerate", front.is_finite() and front.dot(n[a]+n[b]+n[c]) > 0.0)
			for j in range(count):
				check("unit normal", n[j].is_finite() and absf(n[j].length()-1.0) < 0.002)
				check("UV range", uv[j].is_finite() and uv[j].x >= 0.0 and uv[j].x <= 1.0 and uv[j].y >= 0.0 and uv[j].y <= 1.0)
			var again := Cup.build(0.002, lip, 0.007, 0.0004, 0.0006, sides)
			check("repeat build", again != null)
			if again != null:
				var other := again.surface_get_arrays(0)
				check("repeat geometry", other[Mesh.ARRAY_VERTEX] == v and other[Mesh.ARRAY_INDEX] == ix)
	for bad in [0.0, -0.01, NAN, INF, 1.1]:
		check("invalid radius", Cup.build(bad, 0.003, 0.007, 0.0004, 0.0006, 16) == null)
	check("wall too thick", Cup.build(0.002,0.003,0.007,0.002,0.0006,16) == null)
	check("floor too thick", Cup.build(0.002,0.003,0.007,0.0004,0.007,16) == null)
	check("near-zero cavity", Cup.build(0.002,0.003,0.007,0.0004,0.0069999,16) == null)
	check("too few sides", Cup.build(0.002,0.003,0.007,0.0004,0.0006,7) == null)
	check("too many sides", Cup.build(0.002,0.003,0.007,0.0004,0.0006,129) == null)
	if failures == 0:
		print("Floral cup candidate checks passed")
	quit(0 if failures == 0 else 1)
