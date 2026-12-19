extends SceneTree
## Proposed fixture for issue #61 comment 7851816644; not executed.
const Normals := preload("res://assets/garden_art/procedural_blossom_petal_morph_normals.gd")
const Refine := preload("res://assets/garden_art/procedural_blossom_petal_subdivision.gd")
const Morph := preload("res://assets/garden_art/procedural_blossom_petal_lod_morph.gd")
var failures := 0

func _initialize() -> void:
    call_deferred("verify")

func check(label: String, condition: bool) -> void:
    if not condition:
        failures += 1
        push_error(label)

func compare(start: PackedVector3Array, finish: PackedVector3Array, ix: PackedInt32Array, alpha: float, threshold: float) -> bool:
    var d := Normals.prepare(start,finish,ix)
    if d.get("ok") != true:
        return false
    var out := Normals.sample(d.a,d.b,d.c,alpha,threshold)
    if out.get("ok") != true:
        return false
    var p := PackedVector3Array()
    var sums := PackedVector3Array()
    p.resize(start.size())
    sums.resize(start.size())
    sums.fill(Vector3.ZERO)
    for i in range(start.size()):
        p[i] = start[i].lerp(finish[i],alpha)
    for j in range(0,ix.size(),3):
        var u := ix[j]
        var v := ix[j+1]
        var w := ix[j+2]
        var n := (p[w]-p[u]).cross(p[v]-p[u])
        for i in [u,v,w]:
            sums[i] += n
    for i in range(start.size()):
        if sums[i].length() <= threshold or sums[i].normalized().distance_to(out.normals[i]) > 1e-4:
            return false
    return true

func verify() -> void:
    var p := PackedVector3Array([Vector3.ZERO,Vector3.UP,Vector3.RIGHT,Vector3(1,1,0)])
    var ix := PackedInt32Array([0,1,2,2,1,3])
    var d := Normals.prepare(p,p,ix)
    if d.get("ok") != true:
        check("constant prerequisite",false)
        quit(1)
        return
    var s := Normals.sample(d.a,d.b,d.c,0.37,1e-8)
    check("clockwise front",s.get("ok") == true and s.normals[0].is_equal_approx(Vector3.BACK))
    var q := p.duplicate()
    q[3].z = 0.8
    q[2].z = -0.25
    for alpha in [0.0,0.37,1.0]:
        check("nonplanar patch",compare(p,q,ix,alpha,1e-8))
    var reversed := Normals.prepare(p,p,PackedInt32Array([0,2,1,2,3,1]))
    if reversed.get("ok") == true:
        var rev := Normals.sample(reversed.a,reversed.b,reversed.c,0.5,1e-8)
        check("reversed front",rev.get("ok") == true and rev.normals[0].is_equal_approx(Vector3.FORWARD))
    else:
        check("reversed prerequisite",false)
    var cancel := PackedVector3Array([Vector3.ZERO,Vector3.UP,Vector3.RIGHT])
    var c := Normals.prepare(cancel,cancel,PackedInt32Array([0,1,2,0,2,1]))
    check("opposing faces prepare",c.get("ok") == true)
    if c.get("ok") == true:
        check("opposing face sum rejected",Normals.sample(c.a,c.b,c.c,0.5,1e-8).get("ok") == false)
    check("unreferenced vertex",Normals.prepare(p,p,PackedInt32Array([0,1,2])).get("ok") == false)
    check("bad index",Normals.prepare(p,p,PackedInt32Array([0,1,4])).get("ok") == false)
    check("repeated index",Normals.prepare(p,p,PackedInt32Array([0,1,1])).get("ok") == false)
    check("invalid alpha",Normals.sample(d.a,d.b,d.c,NAN,1e-8).get("ok") == false)
    check("invalid threshold",Normals.sample(d.a,d.b,d.c,0.5,0.0).get("ok") == false)
    var bad := p.duplicate()
    bad[0] = Vector3(INF,0,0)
    check("nonfinite endpoint",Normals.prepare(p,bad,ix).get("ok") == false)
    var levels: Array[Dictionary] = []
    for level in range(6):
        var mesh := Refine.build(0.014,0.011,0.001,0.08,level)
        if mesh.get("ok") != true:
            check("subdivision prerequisite",false)
            quit(1)
            return
        levels.append(mesh)
    for lo in range(5):
        for hi in range(lo+1,6):
            var a := levels[lo]
            var b := levels[hi]
            var m := Morph.prepare(a.vertices,a.uv,a.indices,b.vertices,b.uv,b.indices,lo,hi,1e-7)
            if m.get("ok") != true:
                check("morph prerequisite %d/%d" % [lo,hi],false)
                continue
            for alpha in [0.0,0.37,1.0]:
                check("cup normal %d/%d at %s" % [lo,hi,str(alpha)],compare(m.start,m.end,m.indices,alpha,1e-12))
    if failures == 0:
        print("Petal morph normals candidate checks passed")
    quit(0 if failures == 0 else 1)
