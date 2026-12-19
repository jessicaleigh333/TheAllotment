extends RefCounted
## Issue #61 comment 7851816644; unexecuted fixed-pose reference.
# Offline reference for indexed, smooth, clockwise front faces.
# Controls carry doubled-area sums in m^2. No smoothing across split indices.
static func prepare(start: PackedVector3Array, finish: PackedVector3Array,
        ix: PackedInt32Array) -> Dictionary:
    var n := start.size()
    if n < 3 or n > 65536 or finish.size() != n or ix.is_empty() or ix.size() > 30720 or ix.size()%3 != 0:
        return {"ok":false,"reason":"sizes"}
    var a := PackedVector3Array()
    var b := PackedVector3Array()
    var c := PackedVector3Array()
    var seen := PackedByteArray()
    a.resize(n)
    b.resize(n)
    c.resize(n)
    a.fill(Vector3.ZERO)
    b.fill(Vector3.ZERO)
    c.fill(Vector3.ZERO)
    seen.resize(n)
    seen.fill(0)
    for i in range(n):
        if not start[i].is_finite() or not finish[i].is_finite():
            return {"ok":false,"reason":"position","vertex":i}
    for j in range(0,ix.size(),3):
        var u := ix[j]
        var v := ix[j+1]
        var w := ix[j+2]
        if mini(u,mini(v,w)) < 0 or maxi(u,maxi(v,w)) >= n or u == v or v == w or u == w:
            return {"ok":false,"reason":"index","face":floori(j/3.0)}
        var e := start[v]-start[u]
        var f := start[w]-start[u]
        var g := finish[v]-finish[u]
        var h := finish[w]-finish[u]
        # Reversed cross order for Godot clockwise front faces.
        var x := f.cross(e)
        var y := f.cross(g)*0.5+h.cross(e)*0.5
        var z := h.cross(g)
        if not x.is_finite() or not y.is_finite() or not z.is_finite():
            return {"ok":false,"reason":"face_control","face":floori(j/3.0)}
        for i in [u,v,w]:
            a[i] += x
            b[i] += y
            c[i] += z
            seen[i] = 1
    for i in range(n):
        if seen[i] == 0 or not a[i].is_finite() or not b[i].is_finite() or not c[i].is_finite():
            return {"ok":false,"reason":"vertex_control","vertex":i}
    return {"ok":true,"a":a,"b":b,"c":c}

static func sample(a: PackedVector3Array,b: PackedVector3Array,c: PackedVector3Array,
        alpha: float, min_sum_m2: float) -> Dictionary:
    if a.is_empty() or a.size() > 65536 or a.size() != b.size() or a.size() != c.size() or not is_finite(alpha) or alpha < 0.0 or alpha > 1.0 or not is_finite(min_sum_m2) or min_sum_m2 <= 0.0:
        return {"ok":false,"reason":"sample_inputs"}
    var normals := PackedVector3Array()
    normals.resize(a.size())
    var s := 1.0-alpha
    for i in range(a.size()):
        if not a[i].is_finite() or not b[i].is_finite() or not c[i].is_finite():
            return {"ok":false,"reason":"control","vertex":i}
        var q := a[i]*(s*s)+b[i]*(2.0*s*alpha)+c[i]*(alpha*alpha)
        var mag := q.length()
        if not q.is_finite() or not is_finite(mag) or mag <= min_sum_m2:
            return {"ok":false,"reason":"ambiguous_normal","vertex":i}
        normals[i] = q/mag
        if not normals[i].is_finite():
            return {"ok":false,"reason":"normal","vertex":i}
    return {"ok":true,"normals":normals}
