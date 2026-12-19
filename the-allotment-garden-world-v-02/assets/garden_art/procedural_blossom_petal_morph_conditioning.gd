extends RefCounted
## Issue #61 comment 7854602205; unexecuted candidate.
# Offline companion to sign certificate; same immutable control arrays,
# same expected sign, pose and chart. q is Bernstein, not power basis.
static func condition(q: PackedVector3Array, u: PackedVector3Array,
        v: PackedVector3Array, sign_result: Dictionary,
        triple_error_m4: float, norm_relative_pad: float,
        min_normal_m2: float, min_derivative_m: float,
        min_cosine: float) -> Dictionary:
    if q.size() != 3 or u.size() != 2 or v.size() != 2:
        return {"ok":false,"reason":"controls"}
    if sign_result.get("ok",false) != true:
        return {"ok":false,"reason":"sign_not_certified"}
    var raw: Variant = sign_result.get("lower_m4",null)
    if not (raw is float or raw is int):
        return {"ok":false,"reason":"missing_lower_bound"}
    for x in [float(raw),triple_error_m4,norm_relative_pad,
            min_normal_m2,min_derivative_m,min_cosine]:
        if not is_finite(x) or x <= 0.0:
            return {"ok":false,"reason":"policy"}
    if min_cosine >= 1.0:
        return {"ok":false,"reason":"cosine_policy"}
    var lower := float(raw)-triple_error_m4
    if lower <= 0.0:
        return {"ok":false,"reason":"error_allowance"}
    var maxima := PackedFloat64Array()
    for controls in [q,u,v]:
        var m := 0.0
        for p in controls:
            if not p.is_finite():
                return {"ok":false,"reason":"nonfinite_control"}
            var length_p: float = p.length()
            if not is_finite(length_p):
                return {"ok":false,"reason":"nonfinite_length"}
            m = maxf(m,length_p)
        m *= 1.0+norm_relative_pad
        if not is_finite(m) or m <= 0.0:
            return {"ok":false,"reason":"upper_bound"}
        maxima.append(m)
    var Q := maxima[0]
    var A := maxima[1]
    var B := maxima[2]
    # Sequential division avoids avoidable intermediate product overflow.
    var normal_lb := lower/A/B
    var projected_lb := lower/Q/B
    var v_lb := lower/Q/A
    var cosine_lb := projected_lb/A
    for bound in [normal_lb,projected_lb,v_lb,cosine_lb]:
        if not is_finite(bound) or bound <= 0.0:
            return {"ok":false,"reason":"numeric_range"}
    if cosine_lb > 1.0:
        return {"ok":false,"reason":"inconsistent_bound"}
    var passed := normal_lb > min_normal_m2 and projected_lb > min_derivative_m and v_lb > min_derivative_m and cosine_lb > min_cosine
    return {"ok":passed,
        "reason":"certified_conditioning" if passed else "conditioning_unresolved",
        "normal_lower_m2":normal_lb,"projected_lower_m":projected_lb,
        "v_lower_m":v_lb,"signed_cosine_lower":cosine_lb}
