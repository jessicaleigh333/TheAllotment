extends SceneTree
const Sampler := preload("res://assets/garden_art/procedural_organ_hair_roots.gd")
var failures := 0

func check(condition: bool, label: String) -> void:
    if not condition:
        failures += 1
        push_error(label)

func _initialize() -> void:
    var v := PackedVector3Array([Vector3.ZERO, Vector3(0.002,0,0), Vector3(0,0,0.002)])
    var n := PackedVector3Array([Vector3.UP,Vector3.UP,Vector3.UP])
    var idx := PackedInt32Array([0,1,2])
    var large := Sampler.sample_roots(v,n,idx,128,17)
    var small := Sampler.sample_roots(v,n,idx,16,17)
    var repeat := Sampler.sample_roots(v,n,idx,128,17)
    check(large.ok and small.ok and repeat.ok, "valid sample")
    if large.ok and small.ok and repeat.ok:
        check(large.roots.size() == 128 and small.roots.size() == 16, "counts")
        check(large.roots == repeat.roots and large.directions == repeat.directions and large.triangles == repeat.triangles, "repeat")
        for i in range(16):
            check(small.roots[i] == large.roots[i] and small.directions[i] == large.directions[i] and small.triangles[i] == large.triangles[i], "LOD prefix")
        for i in range(large.roots.size()):
            var p: Vector3 = large.roots[i]
            check(absf(p.y) <= 1e-8 and p.x >= -1e-8 and p.z >= -1e-8 and p.x + p.z <= 0.002 + 1e-8, "inside triangle")
            check(large.directions[i].is_equal_approx(Vector3.UP) and large.triangles[i] == 0, "outward root")
    var empty := Sampler.sample_roots(v,n,idx,0,17)
    check(empty.ok and empty.get("roots", [null]).is_empty(), "zero roots")
    var v2 := v.duplicate()
    v2.append_array(PackedVector3Array([Vector3(0.01,0,0),Vector3(0.014,0,0),Vector3(0.01,0,0.004)]))
    var n2 := n.duplicate()
    n2.append_array(n)
    var ratio := Sampler.sample_roots(v2,n2,PackedInt32Array([0,1,2,3,4,5]),4096,17)
    check(ratio.ok, "two triangles")
    if ratio.ok:
        var fraction := float(ratio.triangles.count(1)) / 4096.0
        check(fraction >= 0.75 and fraction <= 0.85, "area ratio statistical fixture")
    var skipped := Sampler.sample_roots(v,n,PackedInt32Array([0,0,0,0,1,2]),16,17)
    check(skipped.ok and skipped.get("triangles", []).count(1) == 16, "skip degenerate")
    check(not Sampler.sample_roots(v,n,PackedInt32Array([0,0,0]),1,17).ok, "all degenerate")
    check(not Sampler.sample_roots(v,n,PackedInt32Array([0,1,3]),1,17).ok, "index outside")
    check(not Sampler.sample_roots(v,PackedVector3Array(),idx,1,17).ok, "missing normals")
    check(not Sampler.sample_roots(v,n,idx,4097,17).ok, "count cap")
    check(not Sampler.sample_roots(v,n,idx,-1,17).ok, "negative count")
    var bad := v.duplicate()
    bad[0] = Vector3(NAN,0,0)
    check(not Sampler.sample_roots(bad,n,idx,1,17).ok, "nonfinite vertex")
    var bad_n := n.duplicate()
    bad_n[0] = Vector3.UP * 2.0
    check(not Sampler.sample_roots(v,bad_n,idx,1,17).ok, "nonunit normal")
    bad_n[0] = Vector3(INF,0,0)
    check(not Sampler.sample_roots(v,bad_n,idx,1,17).ok, "nonfinite normal")
    quit(0 if failures == 0 else 1)
