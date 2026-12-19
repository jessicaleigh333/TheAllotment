extends RefCounted
const MeshHelper := preload("res://assets/garden_art/procedural_organ_hair_mesh_digest.gd")
const Binding := preload("res://assets/garden_art/procedural_organ_hair_snapshot_binding.gd")
const Planner := preload("res://assets/garden_art/procedural_organ_hair_audit_windows.gd")
const Auditor := preload("res://assets/garden_art/procedural_organ_hair_capsule_audit.gd")
# Internal offline composition of the four existing candidate helpers.
# Fixed repository dependencies; no player-supplied scripts.
# No external receipts accepted. One independently reconciled metric-frame group.
static func run(mesh: Mesh, group_id: String, slots: Array, margin_m: float) -> Dictionary:
    var policy := "radius-v1-trusted-runner-v1"
    var actual: Dictionary = MeshHelper.capture(mesh)
    if not actual.get("ok", false):
        return {"ok": false, "reason": "mesh_capture", "detail": actual}
    var snap: Dictionary = Binding.snapshot(group_id, actual.digest, policy, margin_m, slots)
    if not snap.get("ok", false):
        return {"ok": false, "reason": "snapshot", "detail": snap}
    var planned: Dictionary = Planner.plan(snap.rows.size(), actual.vertices)
    if not planned.get("ok", false):
        return planned
    var receipts: Array[Dictionary] = []
    for w in planned.windows:
        if not _unchanged(mesh, group_id, slots, margin_m, policy, actual, snap):
            return {"ok": false, "reason": "input_changed_before", "begin": w.begin}
        var poses: Array[Transform3D] = []
        var roots := PackedVector3Array()
        var tips := PackedVector3Array()
        var radii := PackedFloat64Array()
        for i in range(w.begin, w.end):
            var row: Array = snap.rows[i]
            poses.append(row[1])
            roots.append(row[2])
            tips.append(row[3])
            radii.append(row[4])
        var outcome: Dictionary = Auditor.audit(mesh, poses, roots, tips, radii, poses.size(), margin_m)
        if not _unchanged(mesh, group_id, slots, margin_m, policy, actual, snap):
            return {"ok": false, "reason": "input_changed_after", "begin": w.begin}
        if outcome.get("ok", false) != true:
            return {"ok": false, "reason": "radius_failed", "begin": w.begin, "detail": outcome}
        if typeof(outcome.get("checked")) != TYPE_INT or typeof(outcome.get("required")) != TYPE_INT:
            return {"ok": false, "reason": "audit_count_type", "begin": w.begin}
        if outcome.checked != w.required or outcome.required != w.required:
            return {"ok": false, "reason": "audit_count", "begin": w.begin}
        var receipt := {"ok": true, "begin": w.begin, "end": w.end,
            "checked": outcome.checked, "required": outcome.required,
            "snapshot_digest": snap.digest,
            "window_digest": Binding.window_digest(snap, w.begin, w.end)}
        if not Binding.matches(snap, w.begin, w.end, receipt):
            return {"ok": false, "reason": "window_binding", "begin": w.begin}
        receipts.append(receipt)
    var coverage: Dictionary = Planner.verify(snap.rows.size(), actual.vertices, receipts)
    if not coverage.get("ok", false):
        return coverage
    return {"ok": true, "scope": "static_capsule_radius_only",
        "snapshot_digest": snap.digest, "mesh_digest": actual.digest,
        "checked": coverage.checked, "required": coverage.required, "receipts": receipts}

static func _unchanged(mesh: Mesh, group_id: String, slots: Array, margin_m: float,
        policy: String, baseline: Dictionary, snap: Dictionary) -> bool:
    var now: Dictionary = MeshHelper.capture(mesh)
    if not now.get("ok", false) or now.digest != baseline.digest or now.vertices != baseline.vertices:
        return false
    var current: Dictionary = Binding.snapshot(group_id, now.digest, policy, margin_m, slots)
    return current.get("ok", false) and current.digest == snap.digest
