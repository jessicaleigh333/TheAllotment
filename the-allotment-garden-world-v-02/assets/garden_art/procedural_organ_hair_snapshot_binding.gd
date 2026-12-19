extends RefCounted
## Candidate, unexecuted; issue #61 comment 7834374528.
# Bind capsule audit receipts to ordered slot content, not just range counts.
# The independently obtained mesh_digest must cover actual full-resolution
# vertex arrays, indices, surface order and topology, not a filename.
const MAX_SLOTS := 4096

static func _sha(value: Variant) -> String:
    var h := HashingContext.new()
    if h.start(HashingContext.HASH_SHA256) != OK:
        return ""
    if h.update(var_to_bytes(value)) != OK:
        return ""
    return h.finish().hex_encode()

static func _digest_ok(s: String) -> bool:
    if s.length() != 64:
        return false
    for i in range(s.length()):
        if not "0123456789abcdef".contains(s.substr(i, 1)):
            return false
    return true

# Slots are fixed-order arrays: [stable_id, Transform3D, root, tip, radius_m].
# group_id and policy_revision come from the independently frozen audit input.
# Same Godot build only; this is not a cross-platform persistence format.
static func snapshot(group_id: String, mesh_digest: String, policy_revision: String,
        margin_m: float, slots: Array) -> Dictionary:
    if group_id.is_empty() or policy_revision.is_empty() or not _digest_ok(mesh_digest):
        return {"ok": false, "reason": "identity"}
    if not is_finite(margin_m) or margin_m < 0.0 or slots.is_empty() or slots.size() > MAX_SLOTS:
        return {"ok": false, "reason": "bounds"}
    var ids := {}
    var rows: Array = []
    for raw in slots:
        if typeof(raw) != TYPE_ARRAY or raw.size() != 5:
            return {"ok": false, "reason": "slot_shape"}
        if typeof(raw[0]) != TYPE_STRING or typeof(raw[1]) != TYPE_TRANSFORM3D or typeof(raw[2]) != TYPE_VECTOR3 or typeof(raw[3]) != TYPE_VECTOR3 or typeof(raw[4]) != TYPE_FLOAT:
            return {"ok": false, "reason": "slot_type"}
        var sid: String = raw[0]
        var pose: Transform3D = raw[1]
        var root: Vector3 = raw[2]
        var tip: Vector3 = raw[3]
        var radius: float = raw[4]
        if sid.is_empty() or ids.has(sid) or not pose.is_finite() or not root.is_finite() or not tip.is_finite() or not is_finite(radius) or radius <= 0.0:
            return {"ok": false, "reason": "slot_value"}
        ids[sid] = true
        rows.append([sid, pose, root, tip, radius])
    var digest := _sha(["capsule_snapshot_v1", group_id, mesh_digest, policy_revision, margin_m, rows])
    if not _digest_ok(digest):
        return {"ok": false, "reason": "hash"}
    return {"ok": true, "digest": digest, "rows": rows}

# Recompute snapshot from current actual input before each audit invocation.
# Call with trusted window planner's exact half-open range.
static func window_digest(snap: Dictionary, begin: int, end: int) -> String:
    if snap.get("ok", false) != true or begin < 0 or end <= begin or end > snap.rows.size():
        return ""
    return _sha(["capsule_window_v1", snap.digest, begin, end, snap.rows.slice(begin, end)])

# Attach this binding only inside the trusted adapter, AFTER audit returns.
# Validate against a fresh independently rebuilt snapshot, then run previous
# coverage gate; binding alone does not establish counts or geometric success.
static func matches(snap: Dictionary, begin: int, end: int, receipt: Dictionary) -> bool:
    var expected := window_digest(snap, begin, end)
    return _digest_ok(expected) and receipt.get("snapshot_digest", "") == snap.digest and receipt.get("window_digest", "") == expected
