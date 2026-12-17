extends SceneTree
## Proposed regression fixture for issue #61 comment 7799337140; unexecuted.
const Guard := preload("res://assets/garden_art/procedural_blossom_pose_guard.gd")
const PoseSpace := preload("res://assets/garden_art/procedural_blossom_pose_space.gd")
const Bounds := preload("res://assets/garden_art/procedural_blossom_motion_bounds.gd")
var failures := 0

func _initialize() -> void:
    call_deferred("verify")

func check(label: String, condition: bool) -> void:
    if not condition:
        failures += 1
        push_error(label)

func verify() -> void:
    var batch := AABB(Vector3(-2,-2,-2), Vector3(4,4,4))
    var mesh := AABB(Vector3(1,-0.25,-0.25), Vector3(0.5,0.5,0.5))
    var touch := Transform3D(Basis.IDENTITY, Vector3(0.5,0,0))
    check("identity", Guard.fits(mesh, Transform3D.IDENTITY, batch))
    check("inclusive boundary", Guard.fits(mesh, touch, batch))
    check("escaped pose", not Guard.fits(mesh, Transform3D(Basis.IDENTITY, Vector3(0.51,0,0)), batch))
    check("margin inside", Guard.fits(mesh, Transform3D.IDENTITY, batch, 0.01))
    check("margin blocks boundary", not Guard.fits(mesh, touch, batch, 0.01))
    check("excessive margin", not Guard.fits(mesh, touch, batch, 2.0))
    var reflected := Basis(Vector3(-1,0,0), Vector3.UP, Vector3.BACK)
    check("reflection exact touch", Guard.fits(mesh, Transform3D(reflected, Vector3(-0.5,0,0)), batch))
    check("reflection escaped despite pivot inside", not Guard.fits(mesh, Transform3D(reflected, Vector3(-0.6,0,0)), batch))
    check("flat mesh", Guard.fits(AABB(Vector3.ZERO, Vector3(1,1,0)), Transform3D.IDENTITY, batch))
    check("negative mesh", not Guard.fits(AABB(Vector3.ZERO, Vector3(-1,1,1)), Transform3D.IDENTITY, batch))
    check("invalid batch", not Guard.fits(mesh, Transform3D.IDENTITY, AABB()))
    check("nonfinite box", not Guard.fits(AABB(Vector3.INF, Vector3.ONE), Transform3D.IDENTITY, batch))
    check("nonfinite pose", not Guard.fits(mesh, Transform3D(Basis.IDENTITY, Vector3.INF), batch))
    check("negative margin", not Guard.fits(mesh, touch, batch, -0.01))
    check("nonfinite margin", not Guard.fits(mesh, touch, batch, INF))

    # Independent corner oracle, fixed seed and conservative separation
    # from exact faces to avoid ambiguous floating-point boundary cases.
    var rng := RandomNumberGenerator.new()
    rng.seed = 610933
    for i in range(256):
        var b := Basis(Vector3(1.2,0.3,0.0), Vector3(0.5,0.7,0.0), Vector3(0,0.2,-0.9))
        var pose := Transform3D(b, Vector3(rng.randf_range(-3,3), rng.randf_range(-3,3), rng.randf_range(-3,3)))
        var interior := batch.grow(-0.02)
        var expected := true
        var ambiguous := false
        for k in range(8):
            var p := pose * mesh.get_endpoint(k)
            for axis in range(3):
                if absf(p[axis] - interior.position[axis]) < 0.00001 or absf(p[axis] - interior.end[axis]) < 0.00001:
                    ambiguous = true
                if p[axis] < interior.position[axis] or p[axis] > interior.end[axis]:
                    expected = false
        if not ambiguous:
            check("corner oracle %s" % i, Guard.fits(mesh, pose, batch, 0.02) == expected)

    # Cross-helper contract: use one current parent snapshot for both.
    var parent := Transform3D(Basis(Vector3(2,0,0), Vector3(0.3,1,0), Vector3(0,0,0.5)), Vector3(10,0,0))
    var pivots := AABB(Vector3(9,-1,-1), Vector3(2,2,2))
    var snapshot := PoseSpace.prepare(parent)
    var bounds := Bounds.compute(mesh, pivots, parent, 1.0)
    check("prepare snapshot", snapshot.get("ok", false))
    check("compute bounds", bounds.get("ok", false))
    if snapshot.get("ok", false) and bounds.get("ok", false):
        var good := PoseSpace.local_pose(snapshot, Transform3D(Basis.IDENTITY, Vector3(10,0,0)))
        var bad := PoseSpace.local_pose(snapshot, Transform3D(Basis.IDENTITY, Vector3(100,0,0)))
        check("converted contained pose", good.get("ok", false) and Guard.fits(mesh, good["pose"], bounds["bounds"]))
        check("converted escaped pose", bad.get("ok", false) and not Guard.fits(mesh, bad["pose"], bounds["bounds"]))
    if failures == 0:
        print("Blossom pose guard candidate checks passed")
    quit(0 if failures == 0 else 1)
