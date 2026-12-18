extends SceneTree
## Proposed regression fixture, not executed. Issue #61 comment 7829705602.
const Audit := preload("res://assets/garden_art/procedural_organ_hair_base_clearance.gd")
var failures := 0

func check(condition: bool, label: String) -> void:
    if not condition:
        failures += 1
        push_error(label)

func _initialize() -> void:
    call_deferred("verify")

func verify() -> void:
    var roots := PackedVector3Array([Vector3.ZERO, Vector3(0.000020,0,0)])
    var radii := PackedFloat32Array([0.000006,0.000006])
    var result := Audit.audit(roots,radii,0.000002)
    check(result.get("ok",false) and result.get("clear",false) and result.get("checked",-1) == 1, "separated")
    roots[1].x = 0.000010
    result = Audit.audit(roots,radii,0.000002)
    check(result.get("ok",false) and not result.get("clear",true) and result.get("warning_count",-1) == 1, "potential overlap")
    roots[1] = Vector3.ZERO
    check(Audit.audit(roots,radii,0.0).get("warning_count",-1) == 1, "coincident")
    radii = PackedFloat32Array([0.000003,0.000009])
    roots[1].x = 0.000011
    check(Audit.audit(roots,radii,0.0).get("warning_count",-1) == 1, "unequal radii overlap")
    roots[1].x = 0.000013
    check(Audit.audit(roots,radii,0.0).get("clear",false), "unequal radii separated")
    radii = PackedFloat32Array([1.0/1024.0,1.0/1024.0])
    roots[1].x = 1.0/512.0
    check(Audit.audit(roots,radii,0.0).get("warning_count",-1) == 1, "binary exact tangency")
    roots[1].x += 0.000001
    check(Audit.audit(roots,radii,0.0).get("clear",false), "outside unpadded threshold")
    check(Audit.audit(roots,radii,0.0,0.000002).get("warning_count",-1) == 1, "numeric margin")
    check(not Audit.audit(roots,radii,-1.0).get("ok",true), "negative clearance")
    check(not Audit.audit(roots,radii,0.0,NAN).get("ok",true), "NaN margin")
    check(not Audit.audit(roots,PackedFloat32Array([1.0]),0.0).get("ok",true), "array mismatch")
    check(not Audit.audit(roots,PackedFloat32Array([1.0/1024.0,NAN]),0.0).get("ok",true), "invalid final radius")
    roots[1] = Vector3(INF,0,0)
    check(not Audit.audit(roots,radii,0.0).get("ok",true), "invalid final root")
    result = Audit.audit(PackedVector3Array(),PackedFloat32Array(),0.0)
    check(result.get("ok",false) and result.get("clear",false) and result.get("checked",-1) == 0, "empty")
    result = Audit.audit(PackedVector3Array([Vector3.ZERO]),PackedFloat32Array([0.000006]),0.0)
    check(result.get("ok",false) and result.get("checked",-1) == 0, "single")
    roots.resize(4096)
    radii.resize(4096)
    radii.fill(0.000006)
    for i in range(4096):
        roots[i] = Vector3(float(i)*0.0001,0,0)
    result = Audit.audit(roots,radii,0.0)
    check(result.get("ok",false) and result.get("clear",false) and result.get("checked",-1) == 8386560, "all pairs separated")
    roots.fill(Vector3.ZERO)
    result = Audit.audit(roots,radii,0.0)
    check(result.get("ok",false) and not result.get("clear",true) and result.get("checked",-1) == 8386560 and result.get("warning_count",-1) == 8386560, "all pairs coincident")
    var examples: Array = result.get("examples",[])
    check(examples.size() == 32, "bounded examples")
    if examples.size() == 32:
        check(examples[0].a == 0 and examples[0].b == 1 and examples[31].a == 0 and examples[31].b == 32, "stable examples")
    roots.append(Vector3.ZERO)
    radii.append(0.000006)
    check(not Audit.audit(roots,radii,0.0).get("ok",true), "capacity")
    quit(0 if failures == 0 else 1)
