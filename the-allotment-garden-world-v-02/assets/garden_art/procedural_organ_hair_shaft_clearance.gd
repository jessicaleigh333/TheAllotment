extends RefCounted
## Issue #61 comment 7830765335. Untested visual diagnostic.
# Full-resolution straight shafts, common tightly rebased frame in meters.
# radii enclose the ENTIRE shaft about its finite centerline, after transforms.
# A warning is a possible conflict, not an intersection proof.
static func audit(roots: PackedVector3Array, tips: PackedVector3Array,
        radii: PackedFloat64Array, clearance_m: float = 0.0,
        margin_m: float = 1e-7) -> Dictionary:
    var n := roots.size()
    if n > 4096 or tips.size() != n or radii.size() != n:
        return {"ok": false, "reason": "arrays"}
    if not is_finite(clearance_m) or clearance_m < 0.0 or clearance_m > 0.01 or not is_finite(margin_m) or margin_m < 0.0 or margin_m > 0.001:
        return {"ok": false, "reason": "policy"}
    var lows := PackedVector3Array()
    var highs := PackedVector3Array()
    var axes := PackedVector3Array()
    for i in range(n):
        var a := roots[i]
        var b := tips[i]
        var r := radii[i]
        if not a.is_finite() or not b.is_finite() or a.length() > 0.1 or b.length() > 0.1 or not is_finite(r) or r <= 0.0 or r > 0.01:
            return {"ok": false, "reason": "geometry", "slot": i}
        var delta := b - a
        if delta.length() < 1e-8:
            return {"ok": false, "reason": "short_axis", "slot": i}
        lows.append(Vector3(minf(a.x,b.x), minf(a.y,b.y), minf(a.z,b.z)))
        highs.append(Vector3(maxf(a.x,b.x), maxf(a.y,b.y), maxf(a.z,b.z)))
        axes.append(delta / delta.length())
    var checked := 0
    var warnings := 0
    var examples: Array[Dictionary] = []
    for i in range(n):
        for j in range(i+1,n):
            checked += 1
            var threshold := radii[i] + radii[j] + clearance_m + margin_m
            var gap := Vector3(
                maxf(0.0,maxf(lows[i].x-highs[j].x,lows[j].x-highs[i].x)),
                maxf(0.0,maxf(lows[i].y-highs[j].y,lows[j].y-highs[i].y)),
                maxf(0.0,maxf(lows[i].z-highs[j].z,lows[j].z-highs[i].z)))
            # Distance between centerline AABBs is a lower bound on segment distance.
            if gap.length() > threshold:
                continue
            # Projection along any unit axis supplies another lower bound.
            # Nearly parallel axes skip the optional test, never assume clear.
            var cross_axis := axes[i].cross(axes[j])
            var cross_length := cross_axis.length()
            if cross_length > 0.001:
                var normal := cross_axis / cross_length
                # Use relative coordinates to reduce cancellation.
                var ai := (tips[i]-roots[i]).dot(normal)
                var bj := (roots[j]-roots[i]).dot(normal)
                var bk := (tips[j]-roots[i]).dot(normal)
                var projected_gap := maxf(0.0,maxf(
                    minf(0.0,ai)-maxf(bj,bk),minf(bj,bk)-maxf(0.0,ai)))
                if projected_gap > threshold:
                    continue
            warnings += 1
            if examples.size() < 32:
                examples.append({"a": i, "b": j, "threshold_m": threshold})
    return {"ok": true, "clear": warnings == 0, "pairs_checked": checked,
        "warning_count": warnings, "examples": examples}
