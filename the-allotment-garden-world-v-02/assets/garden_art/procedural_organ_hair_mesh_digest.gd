extends RefCounted
## Issue #61 comment 7835790230. Untested standalone base-geometry candidate.
# Geometry identity for the actual static shared strand mesh, not its filename,
# generator inputs, or a quantized preview. Main-thread/offline only.
const MAX_SURFACES := 64
const MAX_VERTICES := 4096
const MAX_INDICES := 65536

static func capture(mesh: Mesh) -> Dictionary:
    if mesh == null or not (mesh is ArrayMesh or mesh is CylinderMesh):
        return {"ok": false, "reason": "unsupported_mesh"}
    var count := mesh.get_surface_count()
    if count < 1 or count > MAX_SURFACES:
        return {"ok": false, "reason": "surface_count"}
    var rows: Array = []
    var total_v := 0
    var total_i := 0
    for s in range(count):
        var primitive: int = Mesh.PRIMITIVE_TRIANGLES
        if mesh is ArrayMesh:
            primitive = (mesh as ArrayMesh).surface_get_primitive_type(s)
        if primitive != Mesh.PRIMITIVE_TRIANGLES:
            return {"ok": false, "reason": "primitive", "surface": s}
        if not mesh.surface_get_blend_shape_arrays(s).is_empty():
            return {"ok": false, "reason": "blend_shapes", "surface": s}
        var arrays := mesh.surface_get_arrays(s)
        if arrays.size() != Mesh.ARRAY_MAX or typeof(arrays[Mesh.ARRAY_VERTEX]) != TYPE_PACKED_VECTOR3_ARRAY:
            return {"ok": false, "reason": "vertex_array", "surface": s}
        var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
        total_v += vertices.size()
        if vertices.is_empty() or total_v > MAX_VERTICES:
            return {"ok": false, "reason": "vertex_budget", "surface": s}
        for p in vertices:
            if not p.is_finite():
                return {"ok": false, "reason": "nonfinite_vertex", "surface": s}
        var raw: Variant = arrays[Mesh.ARRAY_INDEX]
        var indices := PackedInt32Array()
        if raw != null:
            if typeof(raw) != TYPE_PACKED_INT32_ARRAY:
                return {"ok": false, "reason": "index_type", "surface": s}
            indices = raw
        var indexed := not indices.is_empty()
        var elements := indices.size() if indexed else vertices.size()
        total_i += elements
        if elements % 3 != 0 or total_i > MAX_INDICES:
            return {"ok": false, "reason": "triangle_budget", "surface": s}
        for index in indices:
            if index < 0 or index >= vertices.size():
                return {"ok": false, "reason": "index_range", "surface": s}
        for channel in [Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS]:
            if arrays[channel] != null and not arrays[channel].is_empty():
                return {"ok": false, "reason": "skin", "surface": s}
        rows.append([s, primitive, indexed, vertices, indices])
    var h := HashingContext.new()
    if h.start(HashingContext.HASH_SHA256) != OK:
        return {"ok": false, "reason": "hash_start"}
    if h.update(var_to_bytes(["static_strand_base_geometry_v1", rows])) != OK:
        return {"ok": false, "reason": "hash_update"}
    return {"ok": true, "digest": h.finish().hex_encode(), "vertices": total_v, "elements": total_i}
