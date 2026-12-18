extends SceneTree
const GroupAudit = preload("res://assets/garden_art/procedural_organ_hair_group_clearance.gd")
const ShaftAudit = preload("res://assets/garden_art/procedural_organ_hair_shaft_clearance.gd")
const Q := 1.0 / 8192.0
var failures := 0

func check(condition: bool, description: String) -> void:
    if not condition:
        failures += 1
        push_error(description)

func row(id: String, x: float) -> Array:
    return [id, Transform3D.IDENTITY, Vector3(x,0,0), Vector3(x,Q,0), Q/32.0]

func _initialize() -> void:
    var groups: Array = [
        {"id":"cup","rows":[row("a",0.0),row("b",2.0*Q)]},
        {"id":"pedicel","rows":[row("a",4.0*Q),row("b",6.0*Q)]}
    ]
    for size in [1,2,3,4]:
        var result := GroupAudit.run(groups,ShaftAudit,0.0,0.0,size)
        check(result.get("ok",false) and result.get("unique_pairs_covered",-1)==6 and result.get("pair_evaluations",-1)==6 and result.get("jobs",-1)==(6 if size==1 else 1),"complete four-slot coverage")
    var crossed: Array = groups.duplicate(true)
    crossed[1].rows[1] = row("b",0.0)
    var conflict := GroupAudit.run(crossed,ShaftAudit,0.0,0.0,1)
    check(not conflict.get("ok",true) and conflict.get("reason","")=="possible_overlap" and conflict.get("examples",[])==[[["cup","a"],["pedicel","b"]]],"cross-group conflict and scoped identity")
    var six: Array = groups.duplicate(true)
    six.append({"id":"sepal","rows":[row("a",8.0*Q),row("b",10.0*Q)]})
    var repeated := GroupAudit.run(six,ShaftAudit,0.0,0.0,2)
    check(repeated.get("ok",false) and repeated.get("jobs",-1)==3 and repeated.get("pair_evaluations",-1)==18 and repeated.get("unique_pairs_covered",-1)==15,"repeated within-block pair count")
    var invalid: Array = groups.duplicate(true)
    invalid[1].id = "cup"
    check(not GroupAudit.run(invalid,ShaftAudit).get("ok",true),"duplicate group")
    invalid = groups.duplicate(true)
    invalid[0].rows[1][0] = "a"
    check(not GroupAudit.run(invalid,ShaftAudit).get("ok",true),"duplicate local ID")
    invalid = groups.duplicate(true)
    invalid[0].rows[0][4] = NAN
    check(not GroupAudit.run(invalid,ShaftAudit).get("ok",true),"nonfinite radius")
    invalid = groups.duplicate(true)
    invalid[0].rows[0][4] = 1
    check(not GroupAudit.run(invalid,ShaftAudit).get("ok",true),"snapshot radius type")
    check(not GroupAudit.run([],ShaftAudit).get("ok",true),"empty manifest")
    check(not GroupAudit.run([{"id":"empty","rows":[]}],ShaftAudit).get("ok",true),"empty group")
    check(not GroupAudit.run(groups,ShaftAudit,0.0,0.0,0).get("ok",true),"bad block size")
    var many: Array = []
    for i in range(17):
        many.append(row(str(i),float(i)*2.0*Q))
    check(GroupAudit.run([{"id":"many","rows":many}],ShaftAudit,0.0,0.0,1).get("reason","")=="block_budget","bounded job count")
    print("Group shaft clearance fixture failures: ",failures)
    quit(0 if failures == 0 else 1)
