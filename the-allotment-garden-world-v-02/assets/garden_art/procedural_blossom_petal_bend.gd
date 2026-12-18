extends RefCounted
## Issue #61 comment 7841068046; unexecuted visual candidate.
# Visual-only cylindrical bend in petal mesh-local coordinates.
# Existing petal: +Y length, X width, +Z front, base at attachment_local.
# Read immutable rest arrays every call. Angles in radians, dimensions in meters.
static func bend(rest_vertices: PackedVector3Array,
		rest_normals: PackedVector3Array, attachment_local: Vector3,
		length_m: float, opening_fraction: float,
		closed_bend_rad: float) -> Dictionary:
	var count := rest_vertices.size()
	if count == 0 or count > 65536 or rest_normals.size() != count:
		return {"ok": false, "reason": "arrays"}
	if not attachment_local.is_finite() or not is_finite(length_m) or length_m < 1e-5 or length_m > 10.0:
		return {"ok": false, "reason": "geometry"}
	if not is_finite(opening_fraction) or opening_fraction < 0.0 or opening_fraction > 1.0:
		return {"ok": false, "reason": "fraction"}
	if not is_finite(closed_bend_rad) or absf(closed_bend_rad) > PI/2.0:
		return {"ok": false, "reason": "angle"}
	var u := opening_fraction
	var k := closed_bend_rad * (1.0-u*u*(3.0-2.0*u)) / length_m
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	verts.resize(count)
	norms.resize(count)
	for i in range(count):
		var p := rest_vertices[i] - attachment_local
		var n := rest_normals[i]
		if not p.is_finite() or not n.is_finite() or absf(n.length_squared()-1.0) > 1e-3:
			return {"ok": false, "reason": "vertex_or_normal", "index": i}
		if p.y < -length_m*1e-6 or p.y > length_m*(1.0+1e-6):
			return {"ok": false, "reason": "longitudinal_domain", "index": i}
		var scale_y := 1.0-k*p.z
		# Positive Jacobian: reject local folding near the center of curvature.
		if not is_finite(scale_y) or scale_y < 0.1:
			return {"ok": false, "reason": "fold_risk", "index": i}
		if k == 0.0:
			verts[i] = rest_vertices[i]
			norms[i] = n
			continue
		var a := k*p.y
		var s := sin(a)
		var c := cos(a)
		# Stable (1-cos(a))/k using half-angle; sinc near zero.
		var sinc := 1.0
		if absf(a) > 1e-4:
			sinc = s/a
		else:
			sinc = 1.0-a*a/6.0
		var center_y := p.y*sinc
		var half_s := sin(a*0.5)
		var center_z := 2.0*half_s*half_s/k
		var pos := attachment_local + Vector3(p.x, center_y-p.z*s, center_z+p.z*c)
		# Inverse-transpose Jacobian, not just a rotation of arbitrary normals.
		var ny := n.y/scale_y
		var normal := Vector3(n.x, c*ny-s*n.z, s*ny+c*n.z).normalized()
		if not pos.is_finite() or not normal.is_finite() or normal.length_squared() < 0.5:
			return {"ok": false, "reason": "output", "index": i}
		verts[i] = pos
		norms[i] = normal
	return {"ok": true, "vertices": verts, "normals": norms}
