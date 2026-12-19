extends RefCounted
## Issue #61 comment 7823894825. Untested exterior root sampling candidate.
# Supply ONLY the authored exterior surface of an organ, in local meters.
# Output roots and outward directions; no hairs are rendered by this helper.
static func sample_roots(vertices: PackedVector3Array, normals: PackedVector3Array,
        indices: PackedInt32Array, count: int, seed_value: int) -> Dictionary:
    if count < 0 or count > 4096 or vertices.is_empty() or vertices.size() > 250000:
        return {"ok": false, "reason": "size"}
    if normals.size() != vertices.size() or indices.is_empty() or indices.size() % 3 != 0 or indices.size() > 750000:
        return {"ok": false, "reason": "arrays"}
    for i in range(vertices.size()):
        if not vertices[i].is_finite() or vertices[i].length() > 10.0:
            return {"ok": false, "reason": "vertex"}
        if not normals[i].is_finite() or absf(normals[i].length() - 1.0) > 0.001:
            return {"ok": false, "reason": "normal"}
    var ends := PackedFloat64Array()
    var starts := PackedInt32Array()
    var total := 0.0
    for t in range(0, indices.size(), 3):
        var a := indices[t]
        var b := indices[t + 1]
        var c := indices[t + 2]
        if mini(a, mini(b, c)) < 0 or maxi(a, maxi(b, c)) >= vertices.size():
            return {"ok": false, "reason": "index"}
        var area := 0.5 * (vertices[b] - vertices[a]).cross(vertices[c] - vertices[a]).length()
        if area <= 1e-16:
            continue
        var next := total + area
        if next <= total:
            return {"ok": false, "reason": "area_precision"}
        total = next
        ends.append(total)
        starts.append(t)
    if starts.is_empty():
        return {"ok": false, "reason": "no_area"}
    var rng := RandomNumberGenerator.new()
    rng.seed = seed_value
    var roots := PackedVector3Array()
    var directions := PackedVector3Array()
    var triangles := PackedInt32Array()
    for k in range(count):
        var target := rng.randf() * total
        var lo := 0
        var hi := ends.size() - 1
        while lo < hi:
            var mid := lo + ((hi - lo) >> 1)
            if target < ends[mid]:
                hi = mid
            else:
                lo = mid + 1
        var t := starts[lo]
        var a := indices[t]
        var b := indices[t + 1]
        var c := indices[t + 2]
        var r := sqrt(rng.randf())
        var q := rng.randf()
        var wa := 1.0 - r
        var wb := r * (1.0 - q)
        var wc := r * q
        var direction := normals[a] * wa + normals[b] * wb + normals[c] * wc
        if direction.length_squared() < 1e-8:
            return {"ok": false, "reason": "ambiguous_normal"}
        roots.append(vertices[a] * wa + vertices[b] * wb + vertices[c] * wc)
        directions.append(direction.normalized())
        triangles.append(int(t / 3.0))
    return {"ok": true, "roots": roots, "directions": directions, "triangles": triangles}
