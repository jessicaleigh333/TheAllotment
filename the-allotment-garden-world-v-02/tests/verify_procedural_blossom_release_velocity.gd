extends SceneTree
## Proposed regression fixture for issue #61 comment 7802400357; not executed.
const Release := preload("res://assets/garden_art/procedural_blossom_release_velocity.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("verify")

func check(label: String, condition: bool) -> void:
	if not condition:
		failures += 1
		push_error(label)

func verify() -> void:
	var zero := Vector3.ZERO
	var right := Vector3.RIGHT
	check("ordinary velocity", Release.inherited_velocity(zero, right * 0.1, 0.1, true).is_equal_approx(right))
	check("same speed at shorter interval", Release.inherited_velocity(zero, right * 0.05, 0.05, true).is_equal_approx(right))
	check("cap speed", Release.inherited_velocity(zero, right * 0.3, 0.1, true).is_equal_approx(right * 2.0))
	check("negative direction", Release.inherited_velocity(zero, -right * 0.1, 0.1, true).is_equal_approx(-right))
	check("jump", Release.inherited_velocity(zero, right * 0.6, 0.1, true) == zero)
	check("discontinuous revision", Release.inherited_velocity(zero, right * 0.1, 0.1, false) == zero)
	check("stationary", Release.inherited_velocity(right, right, 0.1, true) == zero)
	for dt in [0.0, -0.1, 0.000001, 0.21, NAN, INF]:
		check("bad interval " + str(dt), Release.inherited_velocity(zero, right * 0.1, dt, true) == zero)
	check("nonfinite old position", Release.inherited_velocity(Vector3.INF, zero, 0.1, true) == zero)
	check("nonfinite new position", Release.inherited_velocity(zero, Vector3.INF, 0.1, true) == zero)
	check("bad speed limit", Release.inherited_velocity(zero, right * 0.1, 0.1, true, 0.2, 0.5, NAN) == zero)
	check("bad gap limit", Release.inherited_velocity(zero, right * 0.1, 0.1, true, 0.0) == zero)
	check("bad jump limit", Release.inherited_velocity(zero, right * 0.1, 0.1, true, 0.2, -0.5) == zero)
	check("custom speed limit", Release.inherited_velocity(zero, right * 0.1, 0.1, true, 0.2, 0.5, 0.25).is_equal_approx(right * 0.25))

	# A persistent tree-local flower center travels because its parent moves.
	var local := Vector3(1, 2, 0)
	var rotation := Basis(Vector3.UP, PI * 0.5)
	var old_tree := Transform3D(rotation, Vector3(10, 0, -5))
	var new_tree := Transform3D(rotation, Vector3(10, 0.1, -5))
	check("world-space parent translation", Release.inherited_velocity(old_tree * local, new_tree * local, 0.1, true).is_equal_approx(Vector3.UP))
	# Diagonal motion must be capped by vector magnitude, not per-axis.
	var diagonal := Vector3(0.2, 0.2, 0.2)
	var capped := Release.inherited_velocity(zero, diagonal, 0.1, true)
	check("diagonal magnitude", is_equal_approx(capped.length(), 2.0))
	check("diagonal direction", capped.normalized().is_equal_approx(diagonal.normalized()))
	if failures == 0:
		print("Blossom release velocity candidate checks passed")
	quit(0 if failures == 0 else 1)
