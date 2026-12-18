extends SceneTree
## Proposed, unexecuted fixture. Issue #61 comment 7828765077.
const Audit := preload("res://assets/garden_art/procedural_organ_hair_contact_audit.gd")
const Sampler := preload("res://assets/garden_art/procedural_organ_hair_roots.gd")
var failures := 0

func check(condition: bool, label: String) -> void:
    if not condition:
        failures += 1
        push_error(label)

func _initialize() -> void:
    call_deferred("verify")

func verify() -> void:
    var vertices := PackedVector3Array([Vector3.ZERO, Vector3(0.002,0,0), Vector3(0,0,0.002), Vector3(0.01,0,0), Vector3(0.012,0,0), Vector3(0.01,0,0.002)])
    var normals := PackedVector3Array()
    normals.resize(6)
    normals.fill(Vector3.UP)
    var indices := PackedInt32Array([0,1,2,3,4,5])
    var root := Vector3(0.0005,0,0.0005)
    var p := PackedVector3Array([root])
    var n := PackedVector3Array([Vector3.UP])
    var slots := PackedInt32Array([0])
    check(Audit.audit(vertices,normals,indices,p,n,slots).ok, "interior")
    for boundary in [Vector3.ZERO, Vector3(0.001,0,0.001)]:
        check(Audit.audit(vertices,normals,indices,PackedVector3Array([boundary]),n,slots).ok, "boundary")
    for bad in [root + Vector3.UP * 2e-7, Vector3(0.0015,0,0.0015)]:
        check(Audit.audit(vertices,normals,indices,PackedVector3Array([bad]),n,slots).get("reason") == "off_surface", "off surface")
    check(not Audit.audit(vertices,normals,indices,p,n,PackedInt32Array([1])).ok, "wrong eligible triangle")
    check(not Audit.audit(vertices,normals,indices,p,n,PackedInt32Array([2])).ok, "invalid ordinal")
    check(not Audit.audit(vertices,normals,indices,p,PackedVector3Array([Vector3.DOWN]),slots).ok, "normal reversed")
    check(not Audit.audit(vertices,normals,indices,p,PackedVector3Array([Vector3.UP*2]),slots).ok, "nonunit normal")
    check(not Audit.audit(vertices,normals,indices,PackedVector3Array([Vector3(NAN,0,0)]),n,slots).ok, "nonfinite root")
    check(not Audit.audit(vertices,PackedVector3Array(),indices,p,n,slots).ok, "missing normals")
    check(not Audit.audit(vertices,normals,PackedInt32Array([0,1,99]),p,n,slots).ok, "bad index")
    check(not Audit.audit(vertices,normals,PackedInt32Array([0,1,1]),p,n,slots).ok, "degenerate")
    check(not Audit.audit(vertices,normals,indices,p,n,slots,0.0).ok, "tolerance")
    check(Audit.audit(vertices,normals,indices,PackedVector3Array(),PackedVector3Array(),PackedInt32Array()).ok, "empty roots")
    var varied := normals.duplicate()
    varied[1] = Vector3(1,1,0).normalized()
    var expected := (Vector3.UP * 0.75 + varied[1] * 0.25).normalized()
    check(Audit.audit(vertices,varied,indices,p,PackedVector3Array([expected]),slots).ok, "interpolated normal")
    var generated := Sampler.sample_roots(vertices,normals,indices,4096,17)
    check(generated.ok, "sampler full capacity")
    if generated.ok:
        var full := Audit.audit(vertices,normals,indices,generated.roots,generated.directions,generated.triangles)
        check(full.ok and full.get("checked", -1) == 4096, "full sampler witness parity")
        var more_p: PackedVector3Array = generated.roots
        var more_n: PackedVector3Array = generated.directions
        var more_slots: PackedInt32Array = generated.triangles
        more_p.append(root)
        more_n.append(Vector3.UP)
        more_slots.append(0)
        check(not Audit.audit(vertices,normals,indices,more_p,more_n,more_slots).ok, "capacity exceeded")
    quit(0 if failures == 0 else 1)
