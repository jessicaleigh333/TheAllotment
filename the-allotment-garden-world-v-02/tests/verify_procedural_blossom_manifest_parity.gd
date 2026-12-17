extends SceneTree
## Issue #61 comment 7822465909. Proposed regression fixture, not executed.
const Gate := preload("res://assets/garden_art/procedural_blossom_manifest_parity.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("verify")

func check(label: String, condition: bool) -> void:
	if not condition:
		failures += 1
		push_error(label)

func verify() -> void:
	var ids := PackedStringArray(["petal/0", "cup"])
	var petal := ArrayMesh.new()
	var cup := ArrayMesh.new()
	var meshes: Array[Mesh] = [petal, cup]
	var shifted := Transform3D(Basis.IDENTITY, Vector3(0.01, 0, 0))
	var poses: Array[Transform3D] = [Transform3D.IDENTITY, shifted]
	var reversed_ids := PackedStringArray(["cup", "petal/0"])
	var reversed_meshes: Array[Mesh] = [cup, petal]
	var reversed_poses: Array[Transform3D] = [shifted, Transform3D.IDENTITY]
	check("order independent", Gate.compare(ids, ids, meshes, poses, reversed_ids, reversed_meshes, reversed_poses)["ok"])
	var one_id := PackedStringArray(["petal/0"])
	var one_mesh: Array[Mesh] = [petal]
	var one_pose: Array[Transform3D] = [Transform3D.IDENTITY]
	check("both omit cup", Gate.compare(ids, one_id, one_mesh, one_pose, one_id, one_mesh, one_pose).get("reason") == "scope_count")
	var wrong_ids := PackedStringArray(["petal/0", "sepal/0"])
	check("wrong scope", Gate.compare(ids, ids, meshes, poses, wrong_ids, meshes, poses).get("reason") == "missing_id")
	var duplicate := PackedStringArray(["petal/0", "petal/0"])
	check("duplicate consumer", Gate.compare(ids, ids, meshes, poses, duplicate, meshes, poses).get("reason") == "invalid_manifest")
	check("duplicate expected", Gate.compare(duplicate, ids, meshes, poses, ids, meshes, poses).get("reason") == "invalid_expected")
	var wrong_meshes: Array[Mesh] = [petal, ArrayMesh.new()]
	check("substituted LOD resource", Gate.compare(ids, ids, meshes, poses, ids, wrong_meshes, poses).get("reason") == "mesh_mismatch")
	var wrong_poses: Array[Transform3D] = [Transform3D.IDENTITY, Transform3D(Basis.IDENTITY, Vector3(0.011,0,0))]
	check("pose mismatch", Gate.compare(ids, ids, meshes, poses, ids, meshes, wrong_poses).get("reason") == "pose_mismatch")
	var shared_meshes: Array[Mesh] = [petal, petal]
	check("shared resource allowed", Gate.compare(ids, ids, shared_meshes, poses, ids, shared_meshes, poses)["ok"])
	wrong_meshes[1] = null
	check("null resource", Gate.compare(ids, ids, meshes, poses, ids, wrong_meshes, poses).get("reason") == "invalid_manifest")
	wrong_poses[1] = Transform3D(Basis.IDENTITY, Vector3(NAN,0,0))
	check("nonfinite pose", Gate.compare(ids, ids, meshes, poses, ids, meshes, wrong_poses).get("reason") == "invalid_manifest")
	check("length mismatch", Gate.compare(ids, ids, meshes, poses, ids, one_mesh, poses).get("reason") == "invalid_manifest")
	check("empty scope", Gate.compare(PackedStringArray(), ids, meshes, poses, ids, meshes, poses).get("reason") == "invalid_expected")
	check("padded ID", Gate.compare(ids, ids, meshes, poses, PackedStringArray(["petal/0", " cup"]), meshes, poses).get("reason") == "invalid_manifest")
	var many_ids := PackedStringArray()
	for i in range(513):
		many_ids.append("slot/%d" % i)
	check("capacity guard", Gate.compare(many_ids, ids, meshes, poses, ids, meshes, poses).get("reason") == "invalid_expected")
	if failures == 0:
		print("Blossom manifest parity candidate checks passed")
	quit(0 if failures == 0 else 1)
