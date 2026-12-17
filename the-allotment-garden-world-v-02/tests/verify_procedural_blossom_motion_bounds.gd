extends SceneTree
# Unexecuted candidate: godot --headless --path . --script res://tests/verify_procedural_blossom_motion_bounds.gd
const Bounds = preload("res://assets/garden_art/procedural_blossom_motion_bounds.gd")
var failures: PackedStringArray = []

func check(condition: bool, label: String) -> void:
    if not condition:
        failures.append(label)

func _initialize() -> void:
    var mesh_box := AABB(Vector3(2, 0, 0), Vector3.ZERO)
    var pivots := AABB(Vector3(10, 0, 0), Vector3.ZERO)
    var first: Dictionary = Bounds.compute(mesh_box, pivots, Transform3D.IDENTITY, 1.0)
    check(first.get("ok", false), "offset pivot accepted")
    if first.get("ok", false):
        var box: AABB = first["bounds"]
        check(box.position.is_equal_approx(Vector3(7.999, -2.001, -2.001)), "offset radius")
        check(box.size.is_equal_approx(Vector3(4.002, 4.002, 4.002)), "offset size")
        check(box.has_point(Vector3(8, 0, 0)), "180-degree rotation included")
    var scaled: Dictionary = Bounds.compute(mesh_box, pivots, Transform3D.IDENTITY, 2.0, 0.5)
    check(scaled.get("ok", false), "scaled radius accepted")
    if scaled.get("ok", false):
        var box: AABB = scaled["bounds"]
        check(is_equal_approx(box.position.x, 5.499) and is_equal_approx(box.end.x, 14.501), "scaled radial displacement")
    var parent := Transform3D(Basis.IDENTITY.scaled(Vector3(2, 4, 0.5)), Vector3(10, 0, 0))
    var transformed: Dictionary = Bounds.compute(mesh_box, pivots, parent, 1.0)
    check(transformed.get("ok", false), "nonuniform parent accepted")
    if transformed.get("ok", false):
        var box: AABB = transformed["bounds"]
        check(box.position.is_equal_approx(Vector3(-1.001, -0.501, -4.001)), "parent local extents")
    check(not Bounds.compute(mesh_box, pivots, Transform3D(Basis.IDENTITY.scaled(Vector3(0, 1, 1)), Vector3.ZERO), 1.0).get("ok", false), "singular parent rejected")
    check(not Bounds.compute(mesh_box, pivots, parent, 0.0).get("ok", false), "zero scale rejected")
    check(not Bounds.compute(mesh_box, pivots, parent, 1.0, -0.1).get("ok", false), "negative displacement rejected")
    check(not Bounds.compute(mesh_box, pivots, parent, 1.0, 0.0, 0.0).get("ok", false), "zero padding rejected")
    check(not Bounds.compute(AABB(Vector3.ZERO, Vector3(-1, 1, 1)), pivots, parent, 1.0).get("ok", false), "negative box rejected")
    check(not Bounds.compute(mesh_box, pivots, parent, INF).get("ok", false), "infinite scale rejected")

    var sample_mesh := AABB(Vector3(-0.01, 0, 0), Vector3(0.03, 0.05, 0.002))
    var sample_pivots := AABB(Vector3(-3, 0.1, -2), Vector3(6, 7, 4))
    var rng := RandomNumberGenerator.new()
    rng.seed = 61
    var parents: Array[Transform3D] = [
        parent,
        Transform3D(Basis.from_euler(Vector3(0.3, 0.7, 0.1)), Vector3(2, 4, 3)),
        Transform3D(Basis(Vector3(-1, 0, 0), Vector3(0.3, 2, 0), Vector3(0, 0.2, 1)), Vector3(-1, 3, 0))
    ]
    for batch_parent in parents:
        var candidate: Dictionary = Bounds.compute(sample_mesh, sample_pivots, batch_parent, 1.5)
        check(candidate.get("ok", false), "sample parent accepted")
        if not candidate.get("ok", false):
            continue
        var box: AABB = candidate["bounds"]
        for trial in range(64):
            var pivot := sample_pivots.position + sample_pivots.size * Vector3(rng.randf(), rng.randf(), rng.randf())
            var rotation := Basis.from_euler(Vector3(rng.randf_range(-PI, PI), rng.randf_range(-PI, PI), rng.randf_range(-PI, PI)))
            var pose := Transform3D(rotation.scaled(Vector3.ONE * 1.5), pivot)
            for corner in range(8):
                var local_point := batch_parent.affine_inverse() * (pose * sample_mesh.get_endpoint(corner))
                check(box.grow(0.0001).has_point(local_point), "sample corner inside continuous bound")
    if failures.is_empty():
        print("Blossom motion bounds fixture passed.")
        quit(0)
    else:
        for failure in failures:
            push_error(failure)
        quit(1)
