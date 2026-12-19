extends SceneTree
## Proposed Godot fixture for #61 comment 7850372497; not executed.
const Gate := preload("res://assets/garden_art/procedural_blossom_petal_morph_magnitude.gd")
const Projected := preload("res://assets/garden_art/procedural_blossom_petal_morph_area.gd")
const Refine := preload("res://assets/garden_art/procedural_blossom_petal_subdivision.gd")
const Morph := preload("res://assets/garden_art/procedural_blossom_petal_lod_morph.gd")
var failures := 0

func _initialize() -> void:
    call_deferred("verify")

func check(label: String, condition: bool) -> void:
    if not condition:
        failures += 1
        push_error(label)

func verify() -> void:
    var start := PackedVector3Array([Vector3.ZERO,Vector3.RIGHT,Vector3.UP])
    var ix := PackedInt32Array([0,1,2])
    check("constant",Gate.audit(start,start,ix,0.5,0.01).get("passes_magnitude_gate") == true)
    var rotate := PackedVector3Array([Vector3.ZERO,Vector3.RIGHT,Vector3.BACK])
    check("depth exhaustion is inconclusive",Gate.audit(start,rotate,ix,0.5,0.01,0).get("passes_magnitude_gate") == false)
    check("perpendicular end is nondegenerate",Gate.audit(start,rotate,ix,0.5,0.01).get("passes_magnitude_gate") == true)
    check("projection remains separate",Projected.audit(start,rotate,ix,0.5,0.01).get("passes_projected_gate") == false)
    var beyond := PackedVector3Array([Vector3.ZERO,Vector3.RIGHT,Vector3(0,-1,1)])
    check("beyond reference plane",Gate.audit(start,beyond,ix,0.3,0.01).get("passes_magnitude_gate") == true)
    var collapse := PackedVector3Array([Vector3.ZERO,-Vector3.RIGHT,-Vector3.UP])
    check("double-root collapse",Gate.audit(start,collapse,ix,0.01,0.001).get("passes_magnitude_gate") == false)
    var crossing := PackedVector3Array([Vector3.ZERO,-1.2*Vector3.RIGHT,-1.8*Vector3.UP])
    check("hidden zero crossings",Gate.audit(start,crossing,ix,0.01,0.001).get("passes_magnitude_gate") == false)
    check("threshold above area",Gate.audit(start,start,ix,1.0,0.01).get("passes_magnitude_gate") == false)
    check("bad index",Gate.audit(start,start,PackedInt32Array([0,1,3]),0.01,0.001).get("ok") == false)
    check("repeated index",Gate.audit(start,start,PackedInt32Array([0,1,1]),0.01,0.001).get("ok") == false)
    check("later bad index",Gate.audit(start,collapse,PackedInt32Array([0,1,2,0,1,9]),0.01,0.001).get("ok") == false)
    check("bad depth",Gate.audit(start,start,ix,0.01,0.001,9).get("ok") == false)
    check("bad margin",Gate.audit(start,start,ix,0.01,0.0).get("ok") == false)
    var nonfinite := start.duplicate()
    nonfinite[2] = Vector3(NAN,0,0)
    check("nonfinite",Gate.audit(start,nonfinite,ix,0.01,0.001).get("ok") == false)
    var levels: Array[Dictionary] = []
    for level in range(6):
        var d := Refine.build(0.014,0.011,0.001,0.08,level)
        if d.get("ok") != true:
            check("subdivision prerequisite",false)
            quit(1)
            return
        levels.append(d)
    for lo in range(5):
        for hi in range(lo+1,6):
            var a := levels[lo]
            var b := levels[hi]
            var m := Morph.prepare(a.vertices,a.uv,a.indices,b.vertices,b.uv,b.indices,lo,hi,1e-7)
            if m.get("ok") != true:
                check("morph prerequisite %d/%d" % [lo,hi],false)
                continue
            var g := Gate.audit(m.start,m.end,m.indices,1e-12,1e-12)
            check("cup pair %d/%d" % [lo,hi],g.get("ok") == true and g.get("passes_magnitude_gate") == true and g.get("face_count") == m.indices.size()/3.0)
    if failures == 0:
        print("Petal morph magnitude candidate checks passed")
    quit(0 if failures == 0 else 1)
