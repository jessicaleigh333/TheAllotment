extends SceneTree
## Untested regression fixture, issue #61 comment 7826451716.
const Audit := preload("res://assets/garden_art/procedural_organ_hair_containment.gd")
const Strands := preload("res://assets/garden_art/procedural_organ_hair_strands.gd")
var failures := 0

func check(condition: bool, label: String) -> void:
    if not condition:
        failures += 1
        push_error(label)

func _initialize() -> void:
    call_deferred("verify")

func triangle() -> ArrayMesh:
    var mesh := ArrayMesh.new()
    var arrays := []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3.ZERO, Vector3.RIGHT, Vector3.UP])
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
    return mesh

func verify() -> void:
    var mesh := triangle()
    var poses: Array[Transform3D] = []
    poses.resize(4096)
    poses.fill(Transform3D.IDENTITY)
    var bounds := AABB(Vector3.ZERO, Vector3.ONE)
    var valid := Audit.audit(mesh, poses, 4096, bounds, 0.0)
    check(valid.ok and valid.get("checked", -1) == 12288, "full capacity inclusive bounds")
    poses[4095] = Transform3D(Basis.IDENTITY, Vector3(2,0,0))
    var bad := Audit.audit(mesh, poses, 4096, bounds, 0.0)
    check(not bad.ok and bad.get("slot", -1) == 4095 and bad.get("vertex", -1) == 0 and bad.get("checked", -1) == 12285, "last slot cannot be skipped")
    check(not Audit.audit(mesh, poses, 4095, bounds).ok, "independent count mismatch")
    poses[4095] = Transform3D.IDENTITY
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mesh.surface_get_arrays(0))
    var two := Audit.audit(mesh, poses, 4096, bounds, 0.0)
    check(two.ok and two.get("checked", -1) == 24576, "second surface accounted")
    var empty: Array[Transform3D] = []
    check(Audit.audit(mesh, empty, 0, bounds).ok, "explicit zero slots")
    check(not Audit.audit(ArrayMesh.new(), empty, 0, bounds).ok, "empty mesh rejected")
    check(not Audit.audit(mesh, poses, 4096, AABB(Vector3.ZERO, -Vector3.ONE)).ok, "negative bounds")
    check(not Audit.audit(mesh, poses, 4096, bounds, NAN).ok, "invalid tolerance")
    poses[0] = Transform3D(Basis.IDENTITY, Vector3(INF,0,0))
    check(not Audit.audit(mesh, poses, 4096, bounds).ok, "nonfinite pose")
    var single: Array[Transform3D] = [Transform3D(Basis(Vector3(0,0,2), Vector3(0,0.5,0), Vector3(-1,0,0)), Vector3.ZERO)]
    check(Audit.audit(mesh, single, 1, AABB(Vector3.ZERO, Vector3(1,0.5,2)), 0.0).ok, "rotated nonuniform scale")
    single[0] = Transform3D(Basis.IDENTITY, Vector3(0.00002,0,0))
    check(not Audit.audit(mesh, single, 1, bounds, 1e-7).ok, "outside tolerance")
    var cone := Strands.make_strand_mesh()
    if cone == null:
        check(false, "shared cone creation")
    else:
        poses.fill(Transform3D.IDENTITY)
        var cone_bounds := AABB(Vector3(-1,-0.5,-1), Vector3(2,1,2))
        var result := Audit.audit(cone, poses, 4096, cone_bounds, 1e-6)
        var n := 0
        for s in range(cone.get_surface_count()):
            n += cone.surface_get_arrays(s)[Mesh.ARRAY_VERTEX].size()
        check(result.ok and n > 0 and result.get("checked",-1) == n*4096, "actual full cone vertex count")
    quit(0 if failures == 0 else 1)
