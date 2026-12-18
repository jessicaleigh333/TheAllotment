extends RefCounted
## Issue #61 comment 7853395539: unexecuted uniform-weight tangent reference, not MikkTSpace.
# Local meters, fixed UVs and clockwise front-face topology.
static func prepare(p0: PackedVector3Array, p1: PackedVector3Array,
        uv: PackedVector2Array, ix: PackedInt32Array, min_uv_det: float) -> Dictionary:
    var n := p0.size()
    if n < 3 or n > 65536 or p1.size() != n or uv.size() != n or ix.is_empty() or ix.size() > 30720 or ix.size()%3 != 0 or not is_finite(min_uv_det) or min_uv_det <= 0.0:
        return {"ok":false,"reason":"inputs"}
    var u0 := PackedVector3Array()
    var v0 := PackedVector3Array()
    var u1 := PackedVector3Array()
    var v1 := PackedVector3Array()
    u0.resize(n)
    v0.resize(n)
    u1.resize(n)
    v1.resize(n)
    u0.fill(Vector3.ZERO)
    v0.fill(Vector3.ZERO)
    u1.fill(Vector3.ZERO)
    v1.fill(Vector3.ZERO)
    var chart := PackedInt32Array()
    chart.resize(n)
    chart.fill(0)
    for i in range(n):
        if not p0[i].is_finite() or not p1[i].is_finite() or not uv[i].is_finite():
            return {"ok":false,"reason":"attribute","vertex":i}
    for j in range(0,ix.size(),3):
        var a := ix[j]
        var b := ix[j+1]
        var c := ix[j+2]
        if mini(a,mini(b,c)) < 0 or maxi(a,maxi(b,c)) >= n or a == b or b == c or c == a:
            return {"ok":false,"reason":"index","offset":j}
        var d := uv[b]-uv[a]
        var e := uv[c]-uv[a]
        var det := d.x*e.y-d.y*e.x
        if not is_finite(det) or absf(det) <= min_uv_det:
            return {"ok":false,"reason":"uv_det","offset":j}
        var sign_uv := 1 if det > 0.0 else -1
        var x0 := p0[b]-p0[a]
        var y0 := p0[c]-p0[a]
        var x1 := p1[b]-p1[a]
        var y1 := p1[c]-p1[a]
        var du0 := (x0*e.y-y0*d.y)/det
        var dv0 := (y0*d.x-x0*e.x)/det
        var du1 := (x1*e.y-y1*d.y)/det
        var dv1 := (y1*d.x-x1*e.x)/det
        if not du0.is_finite() or not dv0.is_finite() or not du1.is_finite() or not dv1.is_finite():
            return {"ok":false,"reason":"derivative","offset":j}
        for i in [a,b,c]:
            if chart[i] != 0 and chart[i] != sign_uv:
                return {"ok":false,"reason":"mixed_uv_orientation","vertex":i}
            chart[i] = sign_uv
            u0[i] += du0
            v0[i] += dv0
            u1[i] += du1
            v1[i] += dv1
    for i in range(n):
        if chart[i] == 0 or not u0[i].is_finite() or not v0[i].is_finite() or not u1[i].is_finite() or not v1[i].is_finite():
            return {"ok":false,"reason":"vertex_sum","vertex":i}
    return {"ok":true,"u0":u0,"v0":v0,"u1":u1,"v1":v1}

static func sample(u0: PackedVector3Array,v0: PackedVector3Array,
        u1: PackedVector3Array,v1: PackedVector3Array,
        normals: PackedVector3Array, alpha: float,
        min_derivative_m: float, min_handedness_cos: float) -> Dictionary:
    var n := u0.size()
    if n < 3 or n > 65536 or v0.size() != n or u1.size() != n or v1.size() != n or normals.size() != n or not is_finite(alpha) or alpha < 0.0 or alpha > 1.0 or not is_finite(min_derivative_m) or min_derivative_m <= 0.0 or not is_finite(min_handedness_cos) or min_handedness_cos <= 0.0 or min_handedness_cos >= 1.0:
        return {"ok":false,"reason":"sample_inputs"}
    var out := PackedFloat32Array()
    out.resize(4*n)
    for i in range(n):
        var normal := normals[i]
        var nl := normal.length()
        if not normal.is_finite() or not is_finite(nl) or absf(nl-1.0) > 0.001:
            return {"ok":false,"reason":"normal","vertex":i}
        normal /= nl
        var u := u0[i].lerp(u1[i],alpha)
        var v := v0[i].lerp(v1[i],alpha)
        var tangent := u-normal*normal.dot(u)
        var tl := tangent.length()
        var vl := v.length()
        if not tangent.is_finite() or not v.is_finite() or not is_finite(tl) or not is_finite(vl) or tl <= min_derivative_m or vl <= min_derivative_m:
            return {"ok":false,"reason":"ambiguous_tangent","vertex":i}
        tangent /= tl
        var h := normal.cross(tangent).dot(v/vl)
        if not is_finite(h) or absf(h) <= min_handedness_cos:
            return {"ok":false,"reason":"ambiguous_handedness","vertex":i}
        out[4*i] = tangent.x
        out[4*i+1] = tangent.y
        out[4*i+2] = tangent.z
        out[4*i+3] = 1.0 if h > 0.0 else -1.0
    return {"ok":true,"tangents":out}
