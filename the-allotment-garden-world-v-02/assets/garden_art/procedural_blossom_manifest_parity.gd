extends RefCounted
## Issue #61 comment 7822465909. Untested full-resolution scope gate.
# Debug/review gate for two independently assembled views of the same
# full-resolution flower. IDs are persistent organ paths, not array slots.
# Mesh resources must remain immutable for the duration of both audits.
static func _index(ids: PackedStringArray, meshes: Array[Mesh],
		poses: Array[Transform3D]) -> Dictionary:
	if ids.is_empty() or ids.size() > 512 or ids.size() != meshes.size() or ids.size() != poses.size():
		return {}
	var by_id := {}
	for i in range(ids.size()):
		var id := ids[i]
		if id.is_empty() or id.strip_edges() != id or by_id.has(id):
			return {}
		if not is_instance_valid(meshes[i]) or not poses[i].is_finite():
			return {}
		by_id[id] = i
	return by_id

static func compare(expected_ids: PackedStringArray,
		bound_ids: PackedStringArray, bound_meshes: Array[Mesh],
		bound_poses: Array[Transform3D],
		audit_ids: PackedStringArray, audit_meshes: Array[Mesh],
		audit_poses: Array[Transform3D]) -> Dictionary:
	var expected := {}
	if expected_ids.is_empty() or expected_ids.size() > 512:
		return {"ok": false, "reason": "invalid_expected"}
	for id in expected_ids:
		if id.is_empty() or id.strip_edges() != id or expected.has(id):
			return {"ok": false, "reason": "invalid_expected"}
		expected[id] = true
	var b := _index(bound_ids, bound_meshes, bound_poses)
	var a := _index(audit_ids, audit_meshes, audit_poses)
	if b.is_empty() or a.is_empty():
		return {"ok": false, "reason": "invalid_manifest"}
	if b.size() != expected.size() or a.size() != expected.size():
		return {"ok": false, "reason": "scope_count"}
	for id in expected_ids:
		if not b.has(id) or not a.has(id):
			return {"ok": false, "reason": "missing_id", "id": id}
		var bi: int = b[id]
		var ai: int = a[id]
		if bound_meshes[bi] != audit_meshes[ai]:
			return {"ok": false, "reason": "mesh_mismatch", "id": id}
		if bound_poses[bi] != audit_poses[ai]:
			return {"ok": false, "reason": "pose_mismatch", "id": id}
	return {"ok": true, "component_count": expected.size()}
