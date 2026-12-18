extends SceneTree
## Proposed, unexecuted regression fixture. Issue #61 comment 7832012623.
const Audit := preload("res://assets/garden_art/procedural_organ_hair_capsule_audit.gd")
const Strands := preload("res://assets/garden_art/procedural_organ_hair_strands.gd")
const Q := 1.0 / 8192.0
var failures := 0

func check(condition: bool, label: String) -> void:
    if not condition:
        failures += 1
        push_error(label)

func _initialize() -> void:
    call_deferred("verify")

func triangle(width: float) -> ArrayMesh:
    var mesh := ArrayMesh.new()
    var arrays := []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(width,0,0),Vector3(0,2*Q,0),Vector3(0,0,width)])
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
    return mesh

func verify() -> void:
    var mesh := triangle(Q)
    var poses: Array[Transform3D] = [Transform3D.IDENTITY]
    var roots := PackedVector3Array([Vector3.ZERO])
    var tips := PackedVector3Array([Vector3(0,Q,0)])
    var radii := PackedFloat64Array([Q])
    var result := Audit.audit(mesh,poses,roots,tips,radii,1,0.0)
    check(result.get("ok",false) and result.get("checked",0) == 3,"binary-exact capsule boundary")
    check(not Audit.audit(mesh,poses,roots,tips,radii,1,Q/16).get("ok",true),"positive spare radius required")
    radii[0] = Q*0.75
    check(not Audit.audit(mesh,poses,roots,tips,radii,1,0.0).get("ok",true),"transverse underbound")
    result = Audit.audit(triangle(Q/4),poses,roots,tips,radii,1,0.0)
    check(not result.get("ok",true) and result.get("reason","") == "radius_underbound" and result.get("vertex",-1) == 1,"finite endpoint overhang")
    radii[0] = Q*2
    var origin := Vector3(4*Q,0,0)
    poses[0] = Transform3D(Basis(Vector3(0,0,2),Vector3.UP,Vector3.LEFT),origin)
    roots[0] = origin
    tips[0] = origin + Vector3.UP*Q
    check(Audit.audit(mesh,poses,roots,tips,radii,1,0.0).get("ok",false),"rotated nonuniform scale")
    radii[0] = Q*1.5
    check(not Audit.audit(mesh,poses,roots,tips,radii,1,0.0).get("ok",true),"scaled underbound")
    check(not Audit.audit(mesh,poses,roots,tips,radii,2).get("ok",true),"count mismatch")
    check(not Audit.audit(mesh,poses,roots,roots,radii,1).get("ok",true),"zero length")
    radii[0] = NAN
    check(not Audit.audit(mesh,poses,roots,tips,radii,1).get("ok",true),"nonfinite radius")
    var cone := Strands.make_strand_mesh()
    var cone_roots := PackedVector3Array([Vector3.ZERO,Vector3(0.001,0,0)])
    var directions := PackedVector3Array([Vector3.UP,Vector3.RIGHT])
    var generated := Strands.build_poses(cone_roots,directions,0.0002,0.000006)
    check(cone != null and generated.get("ok",false),"actual cone and poses")
    if cone != null and generated.get("ok",false):
        var cone_poses: Array[Transform3D] = generated.poses
        var cone_tips := PackedVector3Array([Vector3.UP*0.0002,cone_roots[1]+Vector3.RIGHT*0.0002])
        var padded := PackedFloat64Array([0.0000062,0.0000062])
        var n := 0
        for s in range(cone.get_surface_count()):
            n += cone.surface_get_arrays(s)[Mesh.ARRAY_VERTEX].size()
        result = Audit.audit(cone,cone_poses,cone_roots,cone_tips,padded,2)
        check(result.get("ok",false) and n > 0 and result.get("checked",0) == 2*n,"actual shared cone vertices")
        padded[1] = 0.000003
        check(not Audit.audit(cone,cone_poses,cone_roots,cone_tips,padded,2).get("ok",true),"actual cone underbound")
    poses.resize(4096)
    poses.fill(Transform3D.IDENTITY)
    roots.resize(4096)
    roots.fill(Vector3.ZERO)
    tips.resize(4096)
    tips.fill(Vector3.UP*Q)
    radii.resize(4096)
    radii.fill(Q)
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,mesh.surface_get_arrays(0))
    result = Audit.audit(mesh,poses,roots,tips,radii,4096,0.0)
    check(result.get("ok",false) and result.get("checked",0) == 24576,"all slots and surfaces")
    poses[4095] = Transform3D(Basis.IDENTITY,Vector3.RIGHT*Q)
    result = Audit.audit(mesh,poses,roots,tips,radii,4096,0.0)
    check(not result.get("ok",true) and result.get("slot",-1) == 4095,"last slot corruption")
    print("Capsule radius fixture failures: ",failures)
    quit(0 if failures == 0 else 1)
