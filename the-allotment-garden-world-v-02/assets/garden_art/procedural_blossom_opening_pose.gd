extends RefCounted
# Pure visual adapter: opening_fraction is supplied by the simulation/profile.
# open_pose maps the petal mesh into flower-local space at full opening.
# hinge_mesh is a point in mesh-local space; axis_mesh is a direction there.
# closed_angle_rad is a signed artistic offset from the open pose.
# Returns a flower-local pose; never updates biological state or elapsed time.
static func pose(open_pose: Transform3D, hinge_mesh: Vector3,
		axis_mesh: Vector3, opening_fraction: float,
		closed_angle_rad: float) -> Dictionary:
	if not open_pose.is_finite() or not hinge_mesh.is_finite() or not axis_mesh.is_finite():
		return {"ok": false, "reason": "nonfinite_geometry"}
	if not is_finite(opening_fraction) or opening_fraction < 0.0 or opening_fraction > 1.0:
		return {"ok": false, "reason": "fraction"}
	if not is_finite(closed_angle_rad) or absf(closed_angle_rad) > PI:
		return {"ok": false, "reason": "angle"}
	# Rotation is performed in flower space, not in possibly scaled mesh space.
	# Reject degenerate/rest poses before taking the hinge direction.
	var b := open_pose.basis
	var lx := b.x.length()
	var ly := b.y.length()
	var lz := b.z.length()
	if minf(lx, minf(ly, lz)) < 1e-8 or maxf(lx, maxf(ly, lz)) > 100.0:
		return {"ok": false, "reason": "scale"}
	var unit_basis := Basis(b.x/lx, b.y/ly, b.z/lz)
	if unit_basis.determinant() < 1e-5:
		return {"ok": false, "reason": "singular_or_reflected"}
	var axis_length := axis_mesh.length()
	if not is_finite(axis_length) or axis_length < 1e-8:
		return {"ok": false, "reason": "axis"}
	var axis_flower := b * (axis_mesh / axis_length)
	if not axis_flower.is_finite() or axis_flower.length() < 1e-8:
		return {"ok": false, "reason": "mapped_axis"}
	var hinge := open_pose * hinge_mesh
	if not hinge.is_finite():
		return {"ok": false, "reason": "hinge"}
	if opening_fraction == 1.0 or closed_angle_rad == 0.0:
		return {"ok": true, "pose": open_pose}
	var u := opening_fraction
	var eased := u*u*(3.0-2.0*u)
	var rotation := Basis(axis_flower.normalized(), closed_angle_rad*(1.0-eased))
	var new_basis := rotation * b
	var new_origin := hinge - new_basis * hinge_mesh
	var result := Transform3D(new_basis, new_origin)
	if not result.is_finite():
		return {"ok": false, "reason": "output"}
	return {"ok": true, "pose": result}
