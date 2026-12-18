extends SceneTree
## Proposed fixture for issue #61 comment 7853395539; not executed.
const Tangents := preload("res://assets/garden_art/procedural_blossom_petal_morph_tangents.gd")
const Normals := preload("res://assets/garden_art/procedural_blossom_petal_morph_normals.gd")
var failures := 0

func _initialize() -> void:
    call_deferred("verify")

func check(label: String, condition: bool) -> void:
    if not condition:
        failures += 1
        push_error(label)

func compare(p: PackedVector3Array, q: PackedVector3Array, uv: PackedVector2Array,
        ix: PackedInt32Array, alpha: float, expected_sign: float) -> bool:
    var cache := Tangents.prepare(p,q,uv,ix,1e-8)
    var nc := Normals.prepare(p,q,ix)
    if cache.get("ok") != true or nc.get("ok") != true:
        return false
    var ns := Normals.sample(nc.a,nc.b,nc.c,alpha,1e-8)
    if ns.get("ok") != true:
        return false
    var result := Tangents.sample(cache.u0,cache.v0,cache.u1,cache.v1,ns.normals,alpha,1e-8,1e-5)
    var mid := PackedVector3Array()
    for i in range(p.size()):
        mid.append(p[i].lerp(q[i],alpha))
    var direct := Tangents.prepare(mid,mid,uv,ix,1e-8)
    if result.get("ok") != true or direct.get("ok") != true:
        return false
    var expected := Tangents.sample(direct.u0,direct.v0,direct.u1,direct.v1,ns.normals,0.0,1e-8,1e-5)
    if expected.get("ok") != true or result.tangents.size() != 4*p.size():
        return false
    for i in range(p.size()):
        var t := Vector3(result.tangents[4*i],result.tangents[4*i+1],result.tangents[4*i+2])
        var n: Vector3 = ns.normals[i]
        if absf(t.length()-1.0) > 1e-4 or absf(n.dot(t)) > 1e-4 or result.tangents[4*i+3] != expected_sign:
            return false
        for j in range(4):
            if absf(result.tangents[4*i+j]-expected.tangents[4*i+j]) > 1e-4:
                return false
    return true

func verify() -> void:
    var p := PackedVector3Array([Vector3.ZERO,Vector3.UP,Vector3.RIGHT,Vector3(1,1,0)])
    var q := p.duplicate()
    q[2] = Vector3(1.2,0.1,-0.2)
    q[3] = Vector3(0.9,1.1,0.3)
    var ix := PackedInt32Array([0,1,2,2,1,3])
    var uv := PackedVector2Array([Vector2.ZERO,Vector2(0,1),Vector2(1,0),Vector2.ONE])
    var mirror := PackedVector2Array([Vector2(1,0),Vector2.ONE,Vector2.ZERO,Vector2(0,1)])
    for alpha in [0.0,0.37,1.0]:
        check("normal chart",compare(p,q,uv,ix,alpha,1.0))
        check("mirrored chart",compare(p,q,mirror,ix,alpha,-1.0))
    var bad_uv := uv.duplicate()
    bad_uv[2] = uv[1]
    check("degenerate UV rejected",Tangents.prepare(p,q,bad_uv,ix,1e-8).get("ok") == false)
    var mixed := uv.duplicate()
    mixed[3] = Vector2.ZERO
    check("shared mirrored chart rejected",Tangents.prepare(p,q,mixed,ix,1e-8).get("ok") == false)
    check("unused vertex rejected",Tangents.prepare(p,q,uv,PackedInt32Array([0,1,2]),1e-8).get("ok") == false)
    var d := Tangents.prepare(p,p,uv,ix,1e-8)
    if d.get("ok") == true:
        var ns := PackedVector3Array([Vector3.BACK,Vector3.BACK,Vector3.BACK,Vector3.BACK])
        var r := Tangents.sample(d.u0,d.v0,d.u1,d.v1,ns,0.5,1e-8,1e-5)
        check("flat +X tangent",r.get("ok") == true and absf(r.tangents[0]-1.0) < 1e-5)
        check("wrong normal count",Tangents.sample(d.u0,d.v0,d.u1,d.v1,PackedVector3Array(),0.5,1e-8,1e-5).get("ok") == false)
        check("NaN alpha",Tangents.sample(d.u0,d.v0,d.u1,d.v1,ns,NAN,1e-8,1e-5).get("ok") == false)
        ns[0] = Vector3.RIGHT
        check("zero projected tangent",Tangents.sample(d.u0,d.v0,d.u1,d.v1,ns,0.5,1e-8,1e-5).get("ok") == false)
    else:
        check("flat prerequisite",false)
    if failures == 0:
        print("Petal morph tangent candidate checks passed")
    quit(0 if failures == 0 else 1)
