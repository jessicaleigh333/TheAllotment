extends RefCounted
## Issue #61 comment 7820916103. Untested independent static vertex audit.
# All meshes and poses must be the same FULL-resolution components passed
# to the enclosure builder, in the same rebased metric coordinate frame.
static func audit(meshes: Array[Mesh], poses: Array[Transform3D],
		center: Vector3, radius: float) -> Dictionary:
	var invalid := {"ok": false, "contained": false}
	if meshes.is_empty() or meshes.size() != poses.size() or meshes.size() > 512:
		return invalid
	if not center.is_finite() or center.length_squared() > 100.0:
		return invalid
	if not is_finite(radius) or radius <= 0.0 or radius > 1.0:
		return invalid
	var count := 0
	var max_distance := 0.0
	var first_outside := Vector3i(-1, -1, -1)
	for i in range(meshes.size()):
		var mesh := meshes[i]
		var pose := poses[i]
		if mesh == null or not pose.is_finite():
			return invalid
		if mesh.get_surface_count() == 0 or mesh.get_surface_count() > 256:
			return invalid
		for s in range(mesh.get_surface_count()):
			var arrays := mesh.surface_get_arrays(s)
			if arrays.size() != Mesh.ARRAY_MAX:
				return invalid
			if not (arrays[Mesh.ARRAY_VERTEX] is PackedVector3Array):
				return invalid
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			if vertices.is_empty() or vertices.size() > 250000 - count:
				return invalid
			for v in range(vertices.size()):
				var p: Vector3 = pose * vertices[v]
				if not p.is_finite() or p.length_squared() > 100.0:
					return invalid
				var d := center.distance_to(p)
				if not is_finite(d):
					return invalid
				max_distance = maxf(max_distance, d)
				if d > radius and first_outside.x < 0:
					first_outside = Vector3i(i, s, v)
			count += vertices.size()
	return {"ok": true, "contained": first_outside.x < 0,
		"vertex_count": count, "max_distance_m": max_distance,
		"first_outside": first_outside}
