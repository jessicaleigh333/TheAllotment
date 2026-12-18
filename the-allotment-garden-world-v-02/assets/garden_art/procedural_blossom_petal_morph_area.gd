extends RefCounted
## Issue #61 comment 7849117115; unexecuted candidate.
# Offline fixed-pose geomorph diagnostic. Input positions in meters.
# Thresholds are numerical/render policy, never botanical measurements.
static func projected_min(c: float, b: float, a: float) -> Dictionary:
    if not is_finite(c) or not is_finite(b) or not is_finite(a):
        return {"ok":false}
    var end := (a+b)+c
    if not is_finite(end):
        return {"ok":false}
    var value := minf(c,end)
    var t := 0.0 if c <= end else 1.0
    if a > 0.0:
        # Divide before multiplying by 0.5 to avoid overflow in 2*a.
        var u := -0.5*(b/a)
        if not is_finite(u):
            return {"ok":false}
        if u > 0.0 and u < 1.0:
            var q := (a*u+b)*u+c
            if not is_finite(q):
                return {"ok":false}
            if q < value:
                value = q
                t = u
    return {"ok":true,"min_m2":value,"alpha":t}

static func audit(start: PackedVector3Array, finish: PackedVector3Array,
        ix: PackedInt32Array, min_double_area_m2: float,
        numerical_margin_m2: float) -> Dictionary:
    if start.size() < 3 or start.size() > 65536 or start.size() != finish.size():
        return {"ok":false,"reason":"vertices"}
    if ix.is_empty() or ix.size() > 30720 or ix.size()%3 != 0:
        return {"ok":false,"reason":"indices"}
    if not is_finite(min_double_area_m2) or min_double_area_m2 <= 0.0 or not is_finite(numerical_margin_m2) or numerical_margin_m2 <= 0.0:
        return {"ok":false,"reason":"thresholds"}
    var threshold := min_double_area_m2+numerical_margin_m2
    if not is_finite(threshold):
        return {"ok":false,"reason":"threshold_overflow"}
    for j in range(start.size()):
        if not start[j].is_finite() or not finish[j].is_finite():
            return {"ok":false,"reason":"nonfinite_position","vertex":j}
    var worst := INF
    var worst_face := -1
    var worst_alpha := 0.0
    for i in range(0,ix.size(),3):
        var j := ix[i]
        var k := ix[i+1]
        var l := ix[i+2]
        if mini(j,mini(k,l)) < 0 or maxi(j,maxi(k,l)) >= start.size() or j == k or k == l or j == l:
            return {"ok":false,"reason":"bad_index","face":floori(i/3.0)}
        var e := start[k]-start[j]
        var f := start[l]-start[j]
        var de := (finish[k]-finish[j])-e
        var df := (finish[l]-finish[j])-f
        var n0 := e.cross(f)
        var len := n0.length()
        if not is_finite(len) or len <= threshold:
            return {"ok":false,"reason":"initial_area","face":floori(i/3.0)}
        var n := n0/len
        var c := n.dot(n0)
        var b := n.dot(e.cross(df)+de.cross(f))
        var a := n.dot(de.cross(df))
        var result := projected_min(c,b,a)
        if not result.ok:
            return {"ok":false,"reason":"nonfinite_polynomial","face":floori(i/3.0)}
        var value: float = result.min_m2
        if value < worst:
            worst = value
            worst_face = floori(i/3.0)
            worst_alpha = result.alpha
    return {"ok":true,"passes_projected_gate":worst > threshold,
        "min_projected_double_area_m2":worst,"face":worst_face,
        "alpha":worst_alpha,"threshold_m2":threshold,"face_count":floori(ix.size()/3.0)}
