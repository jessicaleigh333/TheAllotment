extends SceneTree
## Proposed regression fixture for issue #61 comment 7803767092; not executed.
const Petal := preload("res://assets/garden_art/procedural_blossom_petal_mesh.gd")
const Validator := preload("res://assets/garden_art/procedural_mesh_validator.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("verify")

func check(label: String, condition: bool) -> void:
	if not condition:
		failures += 1
		push_error(label)

func verify() -> void:
	# These dimensions are illustrative fixture values, not botanical facts.
	for notch in [0.0, 0.08, 0.2]:
		for cup in [0.0, 0.001]:
			var result := Petal.build(0.015, 0.010, cup, notch)
			check("valid candidate", not result.is_empty())
			if result.is_empty():
				continue
			var mesh: ArrayMesh = result["mesh"]
			check("surface count", mesh.get_surface_count() == 1)
			if mesh.get_surface_count() != 1:
				continue
			var arrays := mesh.surface_get_arrays(0)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
			check("geometry counts", vertices.size() == 11 and indices.size() == 30 and normals.size() == 11 and uvs.size() == 11)
			if vertices.size() != 11 or indices.size() != 30:
				continue
			var bounds := mesh.get_aabb()
			check("metric width", absf(bounds.size.x - 0.010) < 0.000001)
			check("metric length", absf(bounds.size.y - 0.015) < 0.000001)
			check("cup extent", absf(bounds.size.z - cup) < 0.000001)
			check("existing validator", Validator.validate(mesh, 10.0).is_empty())
			for i in range(0, indices.size(), 3):
				var a := vertices[indices[i]]
				var b := vertices[indices[i+1]]
				var c := vertices[indices[i+2]]
				var n := (c-a).cross(b-a)
				check("clockwise nondegenerate", n.is_finite() and n.z > 0.0)
			for n in normals:
				check("finite front normal", n.is_finite() and n.z > 0.0 and absf(n.length()-1.0) < 0.001)
				if cup == 0.0:
					check("planar normal", n.distance_to(Vector3.BACK) < 0.001)
			for uv in uvs:
				check("UV range", uv.is_finite() and uv.x >= 0.0 and uv.x <= 1.0 and uv.y >= 0.0 and uv.y <= 1.0)
			var base: Vector3 = result["attachment_local"]
			check("base vertex", base.is_equal_approx(vertices[1]))
			var anchor := Vector3(3, 2, -5)
			for basis in [Basis.IDENTITY, Basis(Vector3.UP, 1.2)]:
				var origin: Vector3 = anchor - basis * base
				check("base alignment", (origin + basis * base).is_equal_approx(anchor))
			var repeated := Petal.build(0.015, 0.010, cup, notch)
			check("deterministic rebuild", not repeated.is_empty())
			if not repeated.is_empty():
				var repeat_mesh: ArrayMesh = repeated["mesh"]
				var repeat_arrays := repeat_mesh.surface_get_arrays(0)
				check("stable geometry", repeat_arrays[Mesh.ARRAY_VERTEX] == vertices and repeat_arrays[Mesh.ARRAY_INDEX] == indices and repeat_arrays[Mesh.ARRAY_TEX_UV] == uvs)
	for bad in [0.0, -0.01, NAN, INF, 11.0]:
		check("bad length", Petal.build(bad, 0.01, 0.0, 0.0).is_empty())
		check("bad width", Petal.build(0.015, bad, 0.0, 0.0).is_empty())
	for bad in [-0.01, 0.02, NAN, INF]:
		check("bad cup", Petal.build(0.015, 0.01, bad, 0.0).is_empty())
	for bad in [-0.01, 0.21, NAN, INF]:
		check("bad notch", Petal.build(0.015, 0.01, 0.0, bad).is_empty())
	if failures == 0:
		print("Blossom petal mesh candidate checks passed")
	quit(0 if failures == 0 else 1)
