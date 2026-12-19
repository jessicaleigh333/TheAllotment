extends RefCounted
## Untested candidate; issue #61 comment 7838355784.
# Offline static clearance across ALL independently reconciled groups.
# Each group: {"id": String, "rows": Array} of existing snapshot rows
# [stable_id, Transform3D, root, tip, enclosing_radius_m].
# All roots/tips/radii already verified in ONE tightly rebased metric frame.
# shaft_auditor is the pinned trusted script from #7830765335, not player input.
static func run(groups: Array, shaft_auditor: Script, clearance_m: float = 0.0,
        margin_m: float = 1e-7, block_size: int = 2048) -> Dictionary:
    if groups.is_empty() or groups.size() > 64 or shaft_auditor == null or block_size < 1 or block_size > 2048:
        return {"ok": false, "reason": "input"}
    if not is_finite(clearance_m) or clearance_m < 0.0 or clearance_m > 0.01 or not is_finite(margin_m) or margin_m < 0.0 or margin_m > 0.001:
        return {"ok": false, "reason": "policy"}
    var all_rows: Array = []
    var group_ids := {}
    for g in groups:
        if not g is Dictionary or not g.get("id") is String or not g.get("rows") is Array:
            return {"ok": false, "reason": "group"}
        var gid: String = g.id
        if gid.is_empty() or group_ids.has(gid) or g.rows.is_empty() or g.rows.size() > 4096:
            return {"ok": false, "reason": "group_identity"}
        group_ids[gid] = true
        var ids := {}
        for row in g.rows:
            if not row is Array or row.size() != 5:
                return {"ok": false, "reason": "row"}
            if not row[0] is String or row[0].is_empty() or ids.has(row[0]):
                return {"ok": false, "reason": "slot_identity", "group": gid}
            if not row[1] is Transform3D or not row[2] is Vector3 or not row[3] is Vector3 or typeof(row[4]) != TYPE_FLOAT:
                return {"ok": false, "reason": "row_type"}
            var pose: Transform3D = row[1]
            if not pose.is_finite():
                return {"ok": false, "reason": "pose", "group": gid, "id": row[0]}
            var r := float(row[4])
            var a: Vector3 = row[2]
            var b: Vector3 = row[3]
            if not a.is_finite() or not b.is_finite() or a.length() > 0.1 or b.length() > 0.1 or (b-a).length() < 1e-8 or not is_finite(r) or r <= 0.0 or r > 0.01:
                return {"ok": false, "reason": "geometry", "group": gid, "id": row[0]}
            if all_rows.size() >= 8192:
                return {"ok": false, "reason": "slot_budget"}
            ids[row[0]] = true
            all_rows.append([gid, row[0], a, b, r])
    var blocks: Array = []
    for start in range(0, all_rows.size(), block_size):
        blocks.append(all_rows.slice(start, mini(start+block_size, all_rows.size())))
    if blocks.size() > 16:
        return {"ok": false, "reason": "block_budget"}
    # A single block is checked by itself; otherwise every unordered block union.
    # Every cross-block pair appears once; within-block pairs repeat B-1 times.
    var jobs: Array[Vector2i] = []
    if blocks.size() == 1:
        jobs.append(Vector2i(0, -1))
    else:
        for i in range(blocks.size()):
            for j in range(i+1, blocks.size()):
                jobs.append(Vector2i(i,j))
    var planned := 0
    for job in jobs:
        var count: int = blocks[job.x].size()
        if job.y >= 0:
            count += blocks[job.y].size()
        planned += _pairs(count)
    if planned > 64000000:
        return {"ok": false, "reason": "pair_budget", "planned": planned}
    var checked := 0
    for job in jobs:
        var batch: Array = blocks[job.x].duplicate()
        if job.y >= 0:
            batch.append_array(blocks[job.y])
        var roots := PackedVector3Array()
        var tips := PackedVector3Array()
        var radii := PackedFloat64Array()
        for row in batch:
            roots.append(row[2])
            tips.append(row[3])
            radii.append(row[4])
        var expected := _pairs(batch.size())
        var result: Dictionary = shaft_auditor.audit(roots,tips,radii,clearance_m,margin_m)
        if result.get("ok") != true or typeof(result.get("pairs_checked")) != TYPE_INT or result.pairs_checked != expected or typeof(result.get("warning_count")) != TYPE_INT or result.warning_count < 0 or result.warning_count > expected:
            return {"ok": false, "reason": "incomplete_pair_audit", "job": job}
        if result.get("clear") != true or result.warning_count != 0:
            var examples: Array = []
            for e in result.get("examples", []):
                if e is Dictionary and typeof(e.get("a")) == TYPE_INT and typeof(e.get("b")) == TYPE_INT and e.a >= 0 and e.a < e.b and e.b < batch.size():
                    examples.append([batch[e.a].slice(0,2), batch[e.b].slice(0,2)])
            return {"ok": false, "reason": "possible_overlap", "job": job, "examples": examples}
        checked += expected
    if checked != planned:
        return {"ok": false, "reason": "coverage"}
    return {"ok": true, "scope": "static_conservative_shaft_clearance_only",
        "slots": all_rows.size(), "unique_pairs_covered": _pairs(all_rows.size()),
        "pair_evaluations": checked, "jobs": jobs.size()}

static func _pairs(n: int) -> int:
    @warning_ignore("integer_division")
    return n * (n-1) / 2
