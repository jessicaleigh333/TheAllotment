extends RefCounted
## Issue #61 comment 7819194320. Untested full-resolution flower enclosure adapter.
# Full-resolution component-local boxes and component-to-metric transforms.
# Inputs must already include any desired deformation envelope.
static func build(boxes: Array[AABB], poses: Array[Transform3D]) -> Dictionary:
	var invalid := {"ok": false}
	if boxes.is_empty() or boxes.size() != poses.size() or boxes.size() > 512:
		return invalid
	var corners := PackedVector3Array()
	var lo := Vector3(INF, INF, INF)
	var hi := Vector3(-INF, -INF, -INF)
	for i in range(boxes.size()):
		var box := boxes[i]
		var pose := poses[i]
		if not box.is_finite() or not pose.is_finite():
			return invalid
		if box.size.x < 0.0 or box.size.y < 0.0 or box.size.z < 0.0:
			return invalid
		for j in range(8):
			var p: Vector3 = pose * box.get_endpoint(j)
			if not p.is_finite() or p.length_squared() > 100.0:
				return invalid
			corners.append(p)
			lo = Vector3(minf(lo.x, p.x), minf(lo.y, p.y), minf(lo.z, p.z))
			hi = Vector3(maxf(hi.x, p.x), maxf(hi.y, p.y), maxf(hi.z, p.z))
	var center := lo + (hi - lo) * 0.5
	var radius := 0.0
	for p in corners:
		radius = maxf(radius, center.distance_to(p))
	# Engineering pad for ordinary rebased float32 coordinates, not a formal
	# interval-arithmetic bound on arbitrarily ill-conditioned transforms.
	radius += 0.00001
	var stored := PackedFloat32Array([radius])
	if not is_finite(stored[0]) or stored[0] > 1.0:
		return invalid
	return {"ok": true, "center": center, "radius": stored[0]}
