extends RefCounted
## Issue #61 comment 7825259527. Untested visual candidate.
# Validate mesh and transformed geometry before publication. For more than
# 512 hairs, use a separate per-organ batched audit, not the current 512-part
# flower manifest gate. Do not drop hairs merely to fit its diagnostic cap.
# Shared, centered, Y-axis unit cone. Create once on the main thread.
static func make_strand_mesh(sides: int = 6) -> CylinderMesh:
    if sides < 3 or sides > 24:
        return null
    var mesh := CylinderMesh.new()
    mesh.height = 1.0
    mesh.bottom_radius = 1.0
    mesh.top_radius = 0.0
    mesh.radial_segments = sides
    mesh.rings = 0
    mesh.cap_top = false
    mesh.cap_bottom = true
    return mesh

# All distances are organ-local meters. Input order is persistent root order.
# Every strand uses the same authored dimensions; no RNG or re-sampling.
static func build_poses(roots: PackedVector3Array, directions: PackedVector3Array,
        length_m: float, radius_m: float) -> Dictionary:
    if roots.size() != directions.size() or roots.size() > 4096:
        return {"ok": false, "reason": "arrays"}
    if not is_finite(length_m) or not is_finite(radius_m):
        return {"ok": false, "reason": "nonfinite_size"}
    if length_m < 1e-6 or length_m > 0.1 or radius_m < 1e-7 or radius_m > length_m * 0.5:
        return {"ok": false, "reason": "size"}
    var poses: Array[Transform3D] = []
    for i in range(roots.size()):
        var p := roots[i]
        var n := directions[i]
        if not p.is_finite() or p.length() > 10.0 or not n.is_finite() or absf(n.length() - 1.0) > 0.001:
            return {"ok": false, "reason": "root_or_normal", "slot": i}
        n = n.normalized()
        var ref := Vector3.UP if absf(n.dot(Vector3.UP)) < 0.9 else Vector3.RIGHT
        var x := ref.cross(n).normalized()
        var z := x.cross(n).normalized()
        var basis := Basis(x * radius_m, n * length_m, z * radius_m)
        poses.append(Transform3D(basis, p + n * (0.5 * length_m)))
    return {"ok": true, "poses": poses}
