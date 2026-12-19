extends SceneTree
## Proposed regression fixture, unexecuted. Issue #61 comment 7827587816.
const Audit := preload("res://assets/garden_art/procedural_organ_hair_pose_audit.gd")
const L := 0.0002
const R := 0.000006
var failures := 0

func check(condition: bool, label: String) -> void:
    if not condition:
        failures += 1
        push_error(label)

func _initialize() -> void:
    call_deferred("verify")

func pose(p: Vector3, rotation: Basis = Basis.IDENTITY) -> Transform3D:
    return Transform3D(Basis(rotation.x * R, rotation.y * L, rotation.z * R), p + rotation.y * L * 0.5)

func verify() -> void:
    var ids := PackedStringArray(["a", "b"])
    var roots := PackedVector3Array([Vector3.ZERO, Vector3(0.001,0,0)])
    var normals := PackedVector3Array([Vector3.UP, Vector3.UP])
    var poses: Array[Transform3D] = [pose(roots[0]), pose(roots[1])]
    var result := Audit.audit(ids, roots, normals, ids, poses, L, R)
    check(result.ok and result.get("checked", -1) == 2, "valid")
    check(not Audit.audit(ids, roots, normals, PackedStringArray(["b","a"]), poses, L, R).ok, "swapped IDs")
    var swapped: Array[Transform3D] = [poses[1], poses[0]]
    check(not Audit.audit(ids, roots, normals, ids, swapped, L, R).ok, "swapped poses")
    for bad_ids in [PackedStringArray(["a","a"]), PackedStringArray(["","b"])]:
        check(not Audit.audit(bad_ids, roots, normals, bad_ids, poses, L, R).ok, "invalid IDs")
    check(not Audit.audit(ids, roots, normals, PackedStringArray(["a"]), poses, L, R).ok, "count")
    check(not Audit.audit(ids, roots, normals, ids, poses, L, NAN).ok, "nonfinite size")
    for bad_n in [Vector3.ZERO, Vector3.UP*2, Vector3(INF,0,0)]:
        check(not Audit.audit(ids, roots, PackedVector3Array([bad_n,Vector3.UP]), ids, poses, L, R).ok, "bad normal")
    var bad := poses[0]
    bad.origin += Vector3.RIGHT * 1e-5
    var corrupt: Array[Transform3D] = [bad, poses[1]]
    check(not Audit.audit(ids, roots, normals, ids, corrupt, L, R).ok, "displacement")
    bad = poses[0]
    bad.basis.x *= 2.0
    corrupt[0] = bad
    check(not Audit.audit(ids, roots, normals, ids, corrupt, L, R).ok, "wrong radius")
    bad = poses[0]
    bad.basis.x *= -1.0
    corrupt[0] = bad
    check(not Audit.audit(ids, roots, normals, ids, corrupt, L, R).ok, "reflection")
    bad = poses[0]
    bad.basis.x = Vector3(1,0.1,0).normalized() * R
    corrupt[0] = bad
    check(not Audit.audit(ids, roots, normals, ids, corrupt, L, R).ok, "shear")
    bad = poses[0]
    bad.origin.x = INF
    corrupt[0] = bad
    check(not Audit.audit(ids, roots, normals, ids, corrupt, L, R).ok, "nonfinite pose")
    corrupt[0] = pose(roots[0], Basis(Vector3.RIGHT, PI * 0.5))
    check(not Audit.audit(ids, roots, normals, ids, corrupt, L, R).ok, "wrong direction")
    corrupt[0] = pose(roots[0], Basis(Vector3.UP, PI * 0.5))
    check(Audit.audit(ids, roots, normals, ids, corrupt, L, R).ok, "free roll")
    var tilted := Basis(Vector3.RIGHT, PI * 0.25)
    var varied: Array[Transform3D] = [pose(roots[0], Basis(Vector3.RIGHT, PI)), pose(roots[1], tilted)]
    check(Audit.audit(ids, roots, PackedVector3Array([Vector3.DOWN, tilted.y]), ids, varied, L, R).ok, "down and oblique")
    var empty: Array[Transform3D] = []
    check(Audit.audit(PackedStringArray(), PackedVector3Array(), PackedVector3Array(), PackedStringArray(), empty, L, R).ok, "empty")
    var many_ids := PackedStringArray()
    var many_roots := PackedVector3Array()
    var many_normals := PackedVector3Array()
    var many_poses: Array[Transform3D] = []
    for i in range(4097):
        var root := Vector3(float(i) * 0.00001,0,0)
        many_ids.append(str(i))
        many_roots.append(root)
        many_normals.append(Vector3.UP)
        many_poses.append(pose(root))
        if i == 4095:
            result = Audit.audit(many_ids, many_roots, many_normals, many_ids, many_poses, L, R)
            check(result.ok and result.get("checked", -1) == 4096, "full capacity")
    check(not Audit.audit(many_ids, many_roots, many_normals, many_ids, many_poses, L, R).ok, "capacity exceeded")
    quit(0 if failures == 0 else 1)
