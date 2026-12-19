extends SceneTree
## Proposed executable fixture for issue #61; not yet run.
const Life := preload("res://assets/garden_art/procedural_blossom_lifetime.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("verify")

func check(label: String, actual: Vector2, expected: Vector2) -> void:
	if not actual.is_equal_approx(expected):
		failures += 1
		push_error(label + ": expected " + str(expected) + ", got " + str(actual))

func verify() -> void:
	check("airborne hold", Life.petal_life_sample(10.0, -1.0, 12.0, 2.0, 1.0), Vector2(1.0, 0.0))
	check("airborne fade", Life.petal_life_sample(11.5, -1.0, 12.0, 2.0, 1.0), Vector2(0.5, 0.0))
	check("airborne expiry", Life.petal_life_sample(12.0, -1.0, 12.0, 2.0, 1.0), Vector2(0.0, 1.0))
	check("settled hold", Life.petal_life_sample(6.0, 2.0, 12.0, 2.0, 1.0), Vector2(1.0, 0.0))
	check("settled fade", Life.petal_life_sample(6.5, 2.5, 12.0, 2.0, 1.0), Vector2(0.5, 0.0))
	check("settled expiry", Life.petal_life_sample(7.0, 3.0, 12.0, 2.0, 1.0), Vector2(0.0, 1.0))
	check("late contact", Life.petal_life_sample(11.5, 0.0, 12.0, 2.0, 1.0), Vector2(0.5, 0.0))
	check("late contact expiry", Life.petal_life_sample(12.0, 0.5, 12.0, 2.0, 1.0), Vector2(0.0, 1.0))
	check("zero duration before hold", Life.petal_life_sample(5.0, 1.0, 12.0, 2.0, 0.0), Vector2(1.0, 0.0))
	check("zero duration at hold", Life.petal_life_sample(6.0, 2.0, 12.0, 2.0, 0.0), Vector2(0.0, 1.0))
	check("zero duration airborne", Life.petal_life_sample(11.9, -1.0, 12.0, 2.0, 0.0), Vector2(1.0, 0.0))
	check("invalid age", Life.petal_life_sample(-1.0, -1.0, 12.0, 2.0, 1.0), Vector2(0.0, 1.0))
	check("invalid settled age", Life.petal_life_sample(1.0, 2.0, 12.0, 2.0, 1.0), Vector2(0.0, 1.0))
	check("invalid sentinel", Life.petal_life_sample(1.0, -0.5, 12.0, 2.0, 1.0), Vector2(0.0, 1.0))
	check("invalid max life", Life.petal_life_sample(1.0, -1.0, 0.0, 2.0, 1.0), Vector2(0.0, 1.0))
	check("invalid hold", Life.petal_life_sample(1.0, -1.0, 12.0, -2.0, 1.0), Vector2(0.0, 1.0))
	check("invalid duration", Life.petal_life_sample(1.0, -1.0, 12.0, 2.0, -1.0), Vector2(0.0, 1.0))
	check("nonfinite age", Life.petal_life_sample(NAN, -1.0, 12.0, 2.0, 1.0), Vector2(0.0, 1.0))
	check("nonfinite duration", Life.petal_life_sample(1.0, -1.0, 12.0, 2.0, INF), Vector2(0.0, 1.0))
	# Integer frame index avoids cumulative floating-point time error.
	for fps in [30, 60, 120]:
		var previous := 1.0
		for frame in range(12 * fps + 1):
			var age := float(frame) / float(fps)
			var settled := -1.0 if age < 11.5 else age - 11.5
			var sample := Life.petal_life_sample(age, settled, 12.0, 2.0, 1.0)
			if sample.x > previous + 0.00001:
				failures += 1
				push_error("Opacity increased at age " + str(age))
				break
			previous = sample.x
		var half_age := float(23 * fps / 2.0) / float(fps)
		check("equal-age fade at " + str(fps), Life.petal_life_sample(half_age, 0.0, 12.0, 2.0, 1.0), Vector2(0.5, 0.0))
	if failures == 0:
		print("Blossom lifetime candidate checks passed")
	quit(0 if failures == 0 else 1)
