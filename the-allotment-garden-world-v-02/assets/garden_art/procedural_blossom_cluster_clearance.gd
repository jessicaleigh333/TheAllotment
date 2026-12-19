extends RefCounted
## Issue #61 comment 7817400895. Untested broad-phase visual diagnostic.
# Full cluster, before LOD reduction. All centers/radii in one metric frame.
# Radii must conservatively enclose entire flower geometry in that frame.
# Input rows sorted by stable slot; empty pairs != invalid input.
static func audit(slots: PackedInt32Array, centers: PackedVector3Array, radii: PackedFloat32Array, clearance: float = 0.0) -> Dictionary:
	var invalid := {"ok": false, "pairs": []}
	var n := slots.size()
	if n > 64 or centers.size() != n or radii.size() != n:
		return invalid
	if not is_finite(clearance) or clearance < 0.0 or clearance > 1.0:
		return invalid
	for i in range(n):
		if slots[i] < 0 or (i > 0 and slots[i] <= slots[i - 1]):
			return invalid
		if not centers[i].is_finite() or centers[i].length_squared() > 100.0:
			return invalid
		if not is_finite(radii[i]) or radii[i] <= 0.0 or radii[i] > 1.0:
			return invalid
	var pairs: Array[Dictionary] = []
	for i in range(n):
		for j in range(i + 1, n):
			var limit: float = radii[i] + radii[j] + clearance
			var d2 := centers[i].distance_squared_to(centers[j])
			if d2 <= limit * limit:
				pairs.append({"a": slots[i], "b": slots[j], "surface_gap_m": sqrt(d2) - radii[i] - radii[j]})
	return {"ok": true, "pairs": pairs}
