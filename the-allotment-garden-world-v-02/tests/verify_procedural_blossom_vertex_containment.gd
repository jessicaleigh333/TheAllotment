extends SceneTree
## Issue #61 comment 7820916103. Proposed regression fixture; not executed.
const Audit := preload("res://assets/garden_art/procedural_blossom_vertex_containment.gd")
const Enclosure := preload("res://assets/garden_art/procedural_blossom_flower_enclosure.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("verify")

func check(label: String, condition: bool) -> void:
	if not condition:
		failures += 1
		push_error(label)

func add_triangle(mesh: ArrayMesh, offset: Vector3) -> void:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([offset,
		offset + Vector3(0.03125,0,0), offset + Vector3(0,0.03125,0)])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0,1,2])
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)

func verify() -> void:
	var mesh := ArrayMesh.new()
	add_triangle(mesh, Vector3.ZERO)
	var meshes: Array[Mesh] = [mesh]
	var poses: Array[Transform3D] = [Transform3D.IDENTITY]
	var result := Audit.audit(meshes, poses, Vector3.ZERO, 0.03125)
	check("boundary contained", result["ok"] and result["contained"])
	if result["ok"]:
		check("three vertices", result["vertex_count"] == 3)
		check("max distance", result["max_distance_m"] == 0.03125)
		check("no outside", result["first_outside"] == Vector3i(-1,-1,-1))
	result = Audit.audit(meshes, poses, Vector3.ZERO, 0.015625)
	check("undersized sphere", result["ok"] and not result["contained"])
	if result["ok"]:
		check("outside index", result["first_outside"] == Vector3i(0,0,1))
	var origin := Vector3(0.125,0,0)
	poses[0] = Transform3D(Basis.from_scale(Vector3(2,0.5,1)), origin)
	result = Audit.audit(meshes, poses, origin, 0.0625)
	check("scaled boundary", result["ok"] and result["contained"])
	result = Audit.audit(meshes, poses, origin, 0.03125)
	check("scaled outside", result["ok"] and not result["contained"])
	poses[0] = Transform3D.IDENTITY
	var boxes: Array[AABB] = [mesh.get_aabb()]
	var sphere := Enclosure.build(boxes, poses)
	check("real enclosure valid", sphere["ok"])
	if sphere["ok"]:
		result = Audit.audit(meshes, poses, sphere["center"], sphere["radius"])
		check("real mesh enclosed", result["ok"] and result["contained"])
	boxes[0] = AABB(Vector3.ZERO,Vector3(0.001,0.001,0.001))
	sphere = Enclosure.build(boxes, poses)
	check("stale enclosure builds", sphere["ok"])
	if sphere["ok"]:
		result = Audit.audit(meshes, poses, sphere["center"], sphere["radius"])
		check("stale AABB detected", result["ok"] and not result["contained"])
	var second := ArrayMesh.new()
	add_triangle(second, Vector3.ZERO)
	add_triangle(second, Vector3(0.125,0,0))
	meshes.append(second)
	poses.append(Transform3D.IDENTITY)
	result = Audit.audit(meshes, poses, Vector3.ZERO, 0.0625)
	check("second surface outside", result["ok"] and not result["contained"])
	if result["ok"]:
		check("all nine vertices visited", result["vertex_count"] == 9)
		check("correct component/surface", result["first_outside"] == Vector3i(1,1,0))
	check("invalid radius", not Audit.audit(meshes, poses, Vector3.ZERO, 0.0)["ok"])
	check("nonfinite center", not Audit.audit(meshes, poses, Vector3(NAN,0,0), 0.1)["ok"])
	poses.pop_back()
	check("length mismatch", not Audit.audit(meshes, poses, Vector3.ZERO, 0.1)["ok"])
	meshes.pop_back()
	meshes[0] = null
	check("null mesh", not Audit.audit(meshes, poses, Vector3.ZERO, 0.1)["ok"])
	meshes[0] = ArrayMesh.new()
	check("empty mesh", not Audit.audit(meshes, poses, Vector3.ZERO, 0.1)["ok"])
	meshes[0] = mesh
	poses[0] = Transform3D(Basis.IDENTITY,Vector3(11,0,0))
	check("outside metric frame", not Audit.audit(meshes, poses, Vector3.ZERO, 0.1)["ok"])
	if failures == 0:
		print("Blossom vertex containment candidate checks passed")
	quit(0 if failures == 0 else 1)
