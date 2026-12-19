extends SceneTree
## Proposed unexecuted integration regression; issue #61 comment 7837138009.
const Runner := preload("res://assets/garden_art/procedural_organ_hair_audit_runner.gd")
const Q := 1.0 / 8192.0
var failures := 0

func _initialize() -> void:
    call_deferred("verify")

func check(condition: bool, label: String) -> void:
    if not condition:
        failures += 1
        push_error(label)

func make_mesh(triangles: int) -> ArrayMesh:
    var verts := PackedVector3Array()
    for i in range(triangles):
        verts.append(Vector3(Q/4.0, 0, 0))
        verts.append(Vector3(0, Q, 0))
        verts.append(Vector3(0, 0, Q/4.0))
    var arrays := []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = verts
    var mesh := ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
    return mesh

func slot(id: String, radius: float = Q) -> Array:
    return [id, Transform3D.IDENTITY, Vector3.ZERO, Vector3.UP * Q, radius]

func verify() -> void:
    var mesh := make_mesh(1)
    var rows := [slot("a")]
    var good := Runner.run(mesh, "cup", rows, 0.0)
    check(good.get("ok", false) and good.get("checked", -1) == 3 and good.get("required", -1) == 3, "one triangle")
    check(good.get("scope", "") == "static_capsule_radius_only", "limited scope")
    var changed := Runner.run(mesh, "cup", [slot("a", Q/2.0)], 0.0)
    check(changed.get("ok", false) and changed.get("snapshot_digest", "") != good.get("snapshot_digest", ""), "changed radius invalidates identity")
    check(Runner.run(mesh, "cup", [slot("a", Q/8.0)], 0.0).get("reason", "") == "radius_failed", "small radius")
    check(not Runner.run(mesh, "cup", [slot("a"), slot("a")], 0.0).get("ok", false), "duplicate identity")
    check(not Runner.run(mesh, "cup", [], 0.0).get("ok", false), "empty slots")
    check(not Runner.run(ArrayMesh.new(), "cup", rows, 0.0).get("ok", false), "empty mesh")
    # Repeated synthetic triangles and coincident hairs test audit coverage ONLY.
    var large := make_mesh(163)
    var many: Array = []
    for i in range(4096):
        many.append(slot("hair_%d" % i))
    var full := Runner.run(large, "cup", many, 0.0)
    check(full.get("ok", false) and full.get("checked", -1) == 2002944 and full.get("receipts", []).size() == 2, "all 2,002,944 checks")
    many[4095][4] = Q/8.0
    var last := Runner.run(large, "cup", many, 0.0)
    check(not last.get("ok", false) and last.get("reason", "") == "radius_failed" and last.get("begin", -1) == 4089, "failure in last window")
    check(not last.has("receipts"), "no partial success receipts")
    print("Static capsule audit runner fixture failures: ", failures)
    quit(0 if failures == 0 else 1)
