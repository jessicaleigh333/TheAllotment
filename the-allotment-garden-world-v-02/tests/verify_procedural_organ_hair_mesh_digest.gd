extends SceneTree
## Proposed, unexecuted regression fixture; issue #61 comment 7835790230.
const helper := preload("res://assets/garden_art/procedural_organ_hair_mesh_digest.gd")
var failures := 0

func _initialize() -> void:
    call_deferred("verify")

func check(condition: bool, label: String) -> void:
    if not condition:
        failures += 1
        push_error(label)

func triangle_mesh(vertices: PackedVector3Array, indices: PackedInt32Array) -> ArrayMesh:
    var arrays := []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = vertices
    if not indices.is_empty():
        arrays[Mesh.ARRAY_INDEX] = indices
    var mesh := ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
    return mesh

func verify() -> void:
    var cone := CylinderMesh.new()
    cone.radial_segments = 6
    cone.top_radius = 0.0
    var first := helper.capture(cone)
    check(first.get("ok", false), "cone digest")
    check(first.get("digest", "").length() == 64, "SHA-256 length")
    check(helper.capture(cone).get("digest", "") == first.get("digest", "missing"), "repeat capture")
    cone.radial_segments = 8
    var revised := helper.capture(cone)
    check(revised.get("ok", false) and revised.get("digest", "") != first.get("digest", ""), "cone geometry changed")

    var vertices := PackedVector3Array([Vector3.ZERO, Vector3.RIGHT, Vector3.UP])
    var indices := PackedInt32Array([0, 1, 2])
    var before := helper.capture(triangle_mesh(vertices, indices))
    check(before.get("ok", false), "indexed triangle")
    var flipped := helper.capture(triangle_mesh(vertices, PackedInt32Array([0, 2, 1])))
    check(flipped.get("ok", false) and flipped.get("digest", "") != before.get("digest", ""), "winding change")
    var unindexed := helper.capture(triangle_mesh(vertices, PackedInt32Array()))
    check(unindexed.get("ok", false) and unindexed.get("digest", "") != before.get("digest", ""), "index mode change")
    vertices[0] = Vector3(0.000001, 0.0, 0.0)
    var moved := helper.capture(triangle_mesh(vertices, indices))
    check(moved.get("ok", false) and moved.get("digest", "") != before.get("digest", ""), "one micrometer change")
    check(not helper.capture(ArrayMesh.new()).get("ok", false), "empty mesh")
    check(not helper.capture(null).get("ok", false), "null mesh")
    check(not helper.capture(BoxMesh.new()).get("ok", false), "unsupported mesh")
    print("Mesh digest fixture failures: ", failures)
    quit(0 if failures == 0 else 1)
