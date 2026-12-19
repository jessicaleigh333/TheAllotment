extends RefCounted
## Issue #61 comment 7842531475; unexecuted visual candidate.
# Original modeled outline matching the Dec 17 cupped petal.
# Refine offline; do not use as a per-frame growth update.
static func build(length_m: float, width_m: float, cup_m: float,
        notch: float, levels: int) -> Dictionary:
    if not is_finite(length_m) or not is_finite(width_m) or not is_finite(cup_m) or not is_finite(notch):
        return {"ok": false, "reason": "finite"}
    if length_m < 1e-5 or length_m > 10.0 or width_m < 1e-5 or width_m > 10.0:
        return {"ok": false, "reason": "size"}
    if cup_m < 0.0 or cup_m > length_m or notch < 0.0 or notch > 0.2 or levels < 0 or levels > 5:
        return {"ok": false, "reason": "shape_or_level"}
    # Work in normalized XY until final projection. Center stays at y=.53.
    var points: Array[Vector2] = [
        Vector2(0,0.53), Vector2(0,0), Vector2(-.30,.20),
        Vector2(-.50,.65), Vector2(-.35,.95), Vector2(-.14,1),
        Vector2(0,1-notch), Vector2(.14,1), Vector2(.35,.95),
        Vector2(.50,.65), Vector2(.30,.20)]
    var indices := PackedInt32Array()
    for i in range(10):
        indices.append_array(PackedInt32Array([0,i+1,(i+1)%10+1]))
    for level in range(levels):
        var edges := {}
        var next := PackedInt32Array()
        for t in range(0,indices.size(),3):
            var a := indices[t]
            var b := indices[t+1]
            var c := indices[t+2]
            var ab := _midpoint(a,b,points,edges)
            var bc := _midpoint(b,c,points,edges)
            var ca := _midpoint(c,a,points,edges)
            next.append_array(PackedInt32Array([a,ab,ca, ab,b,bc, ca,bc,c, ab,bc,ca]))
        indices = next
    var vertices := PackedVector3Array()
    var normals := PackedVector3Array()
    var uv := PackedVector2Array()
    for p in points:
        # Sample original quadratic cup at new XY, not linear interpolation in Z.
        vertices.append(Vector3(p.x*width_m,(p.y-.53)*length_m,4.0*cup_m*p.x*p.x))
        normals.append(Vector3(-8.0*cup_m*p.x/width_m,0,1).normalized())
        uv.append(Vector2(p.x+.5,1.0-p.y))
    # Exact nominal center and UV match the original generator.
    vertices[0] = Vector3.ZERO
    uv[0] = Vector2(0.5,0.47)
    return {"ok": true, "vertices": vertices, "normals": normals,
        "uv": uv, "indices": indices, "attachment_local": vertices[1]}

static func _midpoint(a: int, b: int, points: Array[Vector2], edges: Dictionary) -> int:
    # One new vertex per undirected edge, including both sides of internal edges.
    var key := Vector2i(mini(a,b),maxi(a,b))
    if edges.has(key):
        return int(edges[key])
    var index := points.size()
    points.append((points[a]+points[b])*0.5)
    edges[key] = index
    return index
