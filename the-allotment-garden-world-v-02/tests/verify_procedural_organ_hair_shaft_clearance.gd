extends SceneTree
const Helper = preload("res://assets/garden_art/procedural_organ_hair_shaft_clearance.gd")
var failures := 0
func check(condition: bool, description: String) -> void:
    if not condition:
        failures += 1
        push_error(description)
func _initialize() -> void:
    var roots := PackedVector3Array([Vector3(-0.0001,0,0),Vector3(0,-0.0001,0)])
    var tips := PackedVector3Array([Vector3(0.0001,0,0),Vector3(0,0.0001,0)])
    var radii := PackedFloat64Array([0.000006,0.000006])
    var crossed := Helper.audit(roots,tips,radii,0.0,0.0)
    check(crossed.get("ok",false) and not crossed.get("clear",true) and crossed.get("warning_count",-1) == 1,"crossed shafts")
    roots[1] = Vector3(0,-0.0001,0.00003)
    tips[1] = Vector3(0,0.0001,0.00003)
    check(Helper.audit(roots,tips,radii,0.0,0.0).get("clear",false),"separated AABBs")
    roots = PackedVector3Array([Vector3(-0.0001,-0.0001,0),Vector3(-0.0001,0.0001,0.00004)])
    tips = PackedVector3Array([Vector3(0.0001,0.0001,0.00004),Vector3(0.0001,-0.0001,0.00008)])
    check(Helper.audit(roots,tips,radii,0.0,0.0).get("clear",false),"skew separating projection")
    roots = PackedVector3Array([Vector3.ZERO,Vector3(0.00001,0,0)])
    tips = PackedVector3Array([Vector3(0,0.0002,0),Vector3(0.00001,0.0002,0)])
    check(not Helper.audit(roots,tips,radii,0.0,0.0).get("clear",true),"parallel possible conflict")
    roots[1] = Vector3(0.00002,0,0)
    tips[1] = Vector3(0.00002,0.0002,0)
    check(Helper.audit(roots,tips,radii,0.0,0.0).get("clear",false),"parallel separated")
    check(not Helper.audit(roots,tips,radii,0.00001,0.0).get("clear",true),"clearance policy")
    var exact := 1.0/65536.0
    roots = PackedVector3Array([Vector3.ZERO,Vector3(2.0*exact,0,0)])
    tips = PackedVector3Array([Vector3(0,0.0002,0),Vector3(2.0*exact,0.0002,0)])
    check(not Helper.audit(roots,tips,PackedFloat64Array([exact,exact]),0.0,0.0).get("clear",true),"touching is a warning")
    check(not Helper.audit(roots,tips,PackedFloat64Array([NAN,exact])).get("ok",true),"nonfinite radius")
    check(not Helper.audit(roots,tips,PackedFloat64Array([exact])).get("ok",true),"wrong count")
    check(not Helper.audit(PackedVector3Array([Vector3.ZERO]),PackedVector3Array([Vector3.ZERO]),PackedFloat64Array([exact])).get("ok",true),"zero-length axis")
    roots.resize(4097)
    check(not Helper.audit(roots,tips,radii).get("ok",true),"capacity reject")
    roots.resize(10)
    tips.resize(10)
    radii.resize(10)
    for i in range(10):
        roots[i] = Vector3.ZERO
        tips[i] = Vector3(0,0.0002,0)
        radii[i] = exact
    var crowded := Helper.audit(roots,tips,radii)
    check(crowded.get("ok",false) and crowded.get("pairs_checked",0) == 45 and crowded.get("warning_count",0) == 45 and crowded.get("examples",[]).size() == 32,"bounded examples and complete count")
    roots.resize(4096)
    tips.resize(4096)
    radii.resize(4096)
    for i in range(4096):
        roots[i] = Vector3(i % 64,0,floori(float(i) / 64.0)) * 0.0001
        tips[i] = roots[i] + Vector3(0,0.0002,0)
        radii[i] = exact
    var full := Helper.audit(roots,tips,radii)
    check(full.get("ok",false) and full.get("clear",false) and full.get("pairs_checked",0) == 8386560,"full capacity separated")
    print("Shaft clearance fixture failures: ",failures)
    quit(0 if failures == 0 else 1)
