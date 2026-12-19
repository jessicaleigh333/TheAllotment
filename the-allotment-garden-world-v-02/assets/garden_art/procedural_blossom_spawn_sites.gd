extends RefCounted
# One selector per live tree. No save data or biological state.
const MAX_ANCHORS := 4096
const MAX_SCAN := 32
var _order: Array[String] = []
var _cursor := 0

# Rebuild only when eligible visible organ membership changes, not each tick.
# IDs must be persistent organ paths, not transient MultiMesh slot indices.
func rebuild(ids: Array[String], visual_seed: int) -> bool:
    _order.clear()
    _cursor = 0
    if ids.size() > MAX_ANCHORS:
        return false
    var seen := {}
    for id in ids:
        if id.is_empty() or seen.has(id):
            return false
        seen[id] = true
    _order.assign(ids)
    _order.sort()
    var rng := RandomNumberGenerator.new()
    rng.seed = visual_seed
    for i in range(_order.size() - 1, 0, -1):
        var j := rng.randi_range(0, i)
        var tmp := _order[i]
        _order[i] = _order[j]
        _order[j] = tmp
    return true

# Fresh eligible flower centers in TREE-LOCAL space, keyed by organ ID.
# Caller supplies actual current visible positions (including any required
# wind deformation), and current tree transform, in the same visual tick.
# Return detached world positions; each ID appears at most once per call.
func take(requested: int, live_local: Dictionary, tree_world: Transform3D) -> Array[Dictionary]:
    var out: Array[Dictionary] = []
    var n := _order.size()
    if requested <= 0 or n == 0 or not tree_world.is_finite():
        return out
    var want := mini(requested, mini(n, MAX_SCAN))
    var scans := mini(n, MAX_SCAN)
    for k in range(scans):
        var id := _order[_cursor]
        _cursor = (_cursor + 1) % n
        var v: Variant = live_local.get(id)
        if not (v is Vector3):
            continue
        var local: Vector3 = v
        if not local.is_finite():
            continue
        var world := tree_world * local
        if not world.is_finite():
            continue
        out.append({"organ_id": id, "world_position": world})
        if out.size() == want:
            break
    return out
