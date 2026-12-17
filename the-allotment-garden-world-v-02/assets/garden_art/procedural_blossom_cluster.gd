extends RefCounted
## Issue #61 comment 7815563007. Untested visual candidate.
# Hub-local +Y is the cluster axis. Each stable slot describes a cubic
# for the pedicel adapter in issue #61 comment 7813808145.
# Geometry only; explicit authored dimensions in meters.
static func build(count: int, base_radius: float, spread: float, rise: float, phase: float) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if count < 1 or count > 64 or not is_finite(phase):
		return result
	for v in [base_radius, spread, rise]:
		if not is_finite(v) or v < 0.0001 or v > 1.0:
			return result
	var offset := fposmod(phase, TAU)
	for slot in range(count):
		var a := offset + TAU * float(slot) / float(count)
		var radial := Vector3(cos(a), 0.0, sin(a))
		var tangent := Vector3(-sin(a), 0.0, cos(a))
		var p0 := radial * base_radius
		var p1 := p0 + Vector3.UP * (0.30 * rise)
		var p3 := p0 + radial * spread + Vector3.UP * rise
		var p2 := p3 - radial * (0.15 * spread) - Vector3.UP * (0.25 * rise)
		result.append({"slot":slot,"p0":p0,"p1":p1,"p2":p2,"p3":p3,"roll_hint":tangent})
	return result

# Select from the full authored topology; never regenerate with a reduced count.
static func visible_slots(full: Array[Dictionary], stride: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if stride < 1 or stride > 64:
		return result
	for row in full:
		if int(row["slot"]) % stride == 0:
			result.append(row.duplicate())
	return result
