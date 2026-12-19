extends RefCounted
## Issue #61 comment 7850372497; unexecuted candidate.
# Offline candidate: quadratic Bezier area vector bound.
# All coordinates in meters; threshold and margin in m^2 (doubled area).
static func _axis_gap(a: float, b: float, c: float) -> float:
    return maxf(0.0, maxf(minf(a, minf(b,c)), -maxf(a,maxf(b,c))))

static func _bound(a: Vector3, b: Vector3, c: Vector3) -> float:
    var x := _axis_gap(a.x,b.x,c.x)
    var y := _axis_gap(a.y,b.y,c.y)
    var z := _axis_gap(a.z,b.z,c.z)
    return sqrt(x*x+y*y+z*z)

static func _prove(a: Vector3,b: Vector3,c: Vector3, threshold: float, remaining: int) -> bool:
    if not a.is_finite() or not b.is_finite() or not c.is_finite():
        return false
    var lower := _bound(a,b,c)
    if not is_finite(lower):
        return false
    if lower > threshold:
        return true
    if remaining == 0:
        return false
    # Halve before adding to avoid avoidable overflow.
    var ab := a*0.5+b*0.5
    var bc := b*0.5+c*0.5
    var mid := ab*0.5+bc*0.5
    return _prove(a,ab,mid,threshold,remaining-1) and _prove(mid,bc,c,threshold,remaining-1)

static func audit(start: PackedVector3Array, finish: PackedVector3Array,
        ix: PackedInt32Array, min_double_area_m2: float,
        numerical_margin_m2: float, depth: int = 8) -> Dictionary:
    if start.size() < 3 or start.size() > 65536 or start.size() != finish.size():
        return {"ok":false,"reason":"vertices"}
    if ix.is_empty() or ix.size() > 30720 or ix.size()%3 != 0:
        return {"ok":false,"reason":"indices"}
    if depth < 0 or depth > 8 or not is_finite(min_double_area_m2) or not is_finite(numerical_margin_m2) or min_double_area_m2 <= 0.0 or numerical_margin_m2 <= 0.0:
        return {"ok":false,"reason":"policy"}
    var threshold := min_double_area_m2+numerical_margin_m2
    if not is_finite(threshold):
        return {"ok":false,"reason":"threshold"}
    for i in range(start.size()):
        if not start[i].is_finite() or not finish[i].is_finite():
            return {"ok":false,"reason":"position","vertex":i}
    # Validate all indices before returning any inconclusive result.
    for i in range(0,ix.size(),3):
        var j := ix[i]
        var k := ix[i+1]
        var l := ix[i+2]
        if mini(j,mini(k,l)) < 0 or maxi(j,maxi(k,l)) >= start.size() or j == k or k == l or j == l:
            return {"ok":false,"reason":"index","face":floori(i/3.0)}
    for i in range(0,ix.size(),3):
        var j := ix[i]
        var k := ix[i+1]
        var l := ix[i+2]
        var e0 := start[k]-start[j]
        var f0 := start[l]-start[j]
        var e1 := finish[k]-finish[j]
        var f1 := finish[l]-finish[j]
        var a := e0.cross(f0)
        var b := e0.cross(f1)*0.5+e1.cross(f0)*0.5
        var c := e1.cross(f1)
        if not a.is_finite() or not b.is_finite() or not c.is_finite():
            return {"ok":false,"reason":"area_coefficients","face":floori(i/3.0)}
        if not _prove(a,b,c,threshold,depth):
            return {"ok":true,"passes_magnitude_gate":false,
                "reason":"not_proven","face":floori(i/3.0),"depth":depth}
    return {"ok":true,"passes_magnitude_gate":true,"face_count":floori(ix.size()/3.0),"depth":depth,"threshold_m2":threshold}
