extends SceneTree
## Untested regression fixture for issue #61 comment 7825259527.
const Strands := preload("res://assets/garden_art/procedural_organ_hair_strands.gd")
const Sampler := preload("res://assets/garden_art/procedural_organ_hair_roots.gd")
var failures := 0

func check(condition: bool, label: String) -> void:
    if not condition:
        failures += 1
        push_error(label)

func _initialize() -> void:
    call_deferred("verify")

func verify() -> void:
    var p := Vector3(0.002, 0, 0)
    var length_m := 0.0002
    var radius_m := 0.000006
    var normals := PackedVector3Array([Vector3.UP, Vector3.DOWN, Vector3.RIGHT, Vector3.FORWARD, Vector3(1,2,3).normalized()])
    var roots := PackedVector3Array()
    roots.resize(normals.size())
    roots.fill(p)
    var result := Strands.build_poses(roots,normals,length_m,radius_m)
    check(result.ok, "valid poses")
    if result.ok:
        for i in range(normals.size()):
            var pose: Transform3D = result.poses[i]
            var b := pose.basis
            check((pose * Vector3(0,-0.5,0)).distance_to(p) < 1e-8, "root anchor")
            check((pose * Vector3(0,0.5,0)).distance_to(p + normals[i] * length_m) < 1e-8, "tip anchor")
            check(b.determinant() > 0.0, "positive orientation")
            check(absf(b.x.length()-radius_m) < 1e-9 and absf(b.y.length()-length_m) < 1e-9 and absf(b.z.length()-radius_m) < 1e-9, "axis dimensions")
            check(absf(b.x.normalized().dot(b.y.normalized())) < 1e-5 and absf(b.y.normalized().dot(b.z.normalized())) < 1e-5 and absf(b.x.normalized().dot(b.z.normalized())) < 1e-5, "orthogonal axes")
    var mesh := Strands.make_strand_mesh()
    check(mesh != null, "valid shared cone")
    if mesh != null:
        var arrays := mesh.surface_get_arrays(0)
        var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
        var has_base := false
        var has_tip := false
        check(not vertices.is_empty(), "mesh vertices")
        for v in vertices:
            var radial := Vector2(v.x,v.z).length()
            check(v.is_finite() and v.y >= -0.50001 and v.y <= 0.50001 and radial <= 1.00001, "cone local extent")
            if absf(v.y+0.5) < 1e-5 and absf(radial-1.0) < 1e-5:
                has_base = true
            if absf(v.y-0.5) < 1e-5 and radial < 1e-5:
                has_tip = true
        check(has_base and has_tip, "actual cone base and tip")
    var tri := PackedVector3Array([Vector3.ZERO,Vector3(0.002,0,0),Vector3(0,0,0.002)])
    var ns := PackedVector3Array([Vector3.UP,Vector3.UP,Vector3.UP])
    var ids := PackedInt32Array([0,1,2])
    var full := Sampler.sample_roots(tri,ns,ids,128,17)
    var short := Sampler.sample_roots(tri,ns,ids,16,17)
    check(full.ok and short.ok, "sampler inputs")
    if full.ok and short.ok:
        var a := Strands.build_poses(full.roots,full.directions,length_m,radius_m)
        var b := Strands.build_poses(short.roots,short.directions,length_m,radius_m)
        var again := Strands.build_poses(full.roots,full.directions,length_m,radius_m)
        check(a.ok and b.ok and again.ok, "sampled strands")
        if a.ok and b.ok and again.ok:
            check(a.poses == again.poses, "repeatability")
            check(a.poses.slice(0,16) == b.poses, "LOD prefix")
    var empty := Strands.build_poses(PackedVector3Array(),PackedVector3Array(),length_m,radius_m)
    check(empty.ok and empty.get("poses", [null]).is_empty(), "empty slots")
    check(not Strands.build_poses(roots,PackedVector3Array(),length_m,radius_m).ok, "mismatched arrays")
    var oversized := PackedVector3Array()
    oversized.resize(4097)
    check(not Strands.build_poses(oversized,oversized,length_m,radius_m).ok, "slot cap")
    for bad in [Vector3.ZERO,Vector3.UP*2.0,Vector3(INF,0,0)]:
        check(not Strands.build_poses(PackedVector3Array([p]),PackedVector3Array([bad]),length_m,radius_m).ok, "invalid normal")
    check(not Strands.build_poses(roots,normals,NAN,radius_m).ok, "NaN length")
    check(not Strands.build_poses(roots,normals,length_m,length_m).ok, "oversize radius")
    check(Strands.make_strand_mesh(2) == null and Strands.make_strand_mesh(25) == null, "side guard")
    quit(0 if failures == 0 else 1)
