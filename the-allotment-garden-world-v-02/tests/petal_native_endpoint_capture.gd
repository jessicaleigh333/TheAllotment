# Issue #61 comment 7860460498 — offline CPU capture candidate; Godot fixture unexecuted.
extends RefCounted
# Offline capture only. Input arrays must be the generator's actual frozen
# fine-topology endpoint and UV arrays, BEFORE ArrayMesh packing or JSON conversion.
const CONTRACT = "petal-qUV-bernstein-clockwise-meters-uniform-face-v1"

static func _width() -> int:
	var p := PackedVector3Array([Vector3(1.0, -2.5, 0.5)]).to_byte_array().hex_encode()
	var u := PackedVector2Array([Vector2(1.0, -2.5)]).to_byte_array().hex_encode()
	if p == "0000803f000020c00000003f" and u == "0000803f000020c0":
		return 4
	if p == "000000000000f03f00000000000004c0000000000000e03f" and u == "000000000000f03f00000000000004c0":
		return 8
	return 0 # Unknown layout, endian order or mixed precision: fail closed.

static func _rows(raw: PackedByteArray, n: int, dim: int, width: int) -> Array:
	var rows: Array = []
	for i in range(n):
		var row: Array = []
		for j in range(dim):
			var k := (i * dim + j) * width
			row.append(raw.slice(k, k + width).hex_encode())
		rows.append(row)
	return rows

static func capture(start: PackedVector3Array, finish: PackedVector3Array,
		uv: PackedVector2Array, indices: PackedInt32Array, keys: Array,
		pose: String, lod_from: int, lod_to: int, exporter: String) -> Dictionary:
	var n := start.size()
	var width := _width()
	if width == 0 or n <= 0 or n > 65536 or finish.size() != n or uv.size() != n or keys.size() != n:
		return {"error": "layout or vertex count"}
	if pose.is_empty() or exporter.is_empty() or lod_from < 0 or lod_to > 5 or lod_to != lod_from + 1:
		return {"error": "identity"}
	if indices.is_empty() or indices.size() > 30720 or indices.size() % 3 != 0:
		return {"error": "index count"}
	for i in range(n):
		if not start[i].is_finite() or not finish[i].is_finite() or not uv[i].is_finite():
			return {"error": "nonfinite vertex"}
		var key: Variant = keys[i]
		if not key is Array or key.size() != 3:
			return {"error": "key shape"}
		for part in key:
			if not part is String or part.is_empty():
				return {"error": "key component"}
	for i in indices:
		if i < 0 or i >= n:
			return {"error": "index range"}
	# Call synchronously on an immutable snapshot; no yield or worker mutation.
	# Independent signed int32 LE serialization check, not a JSON-repacked archive.
	if PackedInt32Array([1, 256, -2]).to_byte_array().hex_encode() != "0100000000010000feffffff":
		return {"error": "unknown index serialization layout"}
	var raw_indices := indices.to_byte_array()
	if raw_indices.size() != indices.size() * 4:
		return {"error": "unexpected index byte count"}
	var a := start.to_byte_array()
	var b := finish.to_byte_array()
	var c := uv.to_byte_array()
	if a.size() != n * 3 * width or b.size() != n * 3 * width or c.size() != n * 2 * width:
		return {"error": "unexpected byte count"}
	var doc := {
		"pose_id": pose, "lod_pair": [lod_from, lod_to],
		"contract": CONTRACT, "exporter_revision": exporter,
		"precision": "binary32" if width == 4 else "binary64",
		"vertex_keys": keys.duplicate(true),
		"start": _rows(a, n, 3, width), "finish": _rows(b, n, 3, width),
		"uv": _rows(c, n, 2, width), "indices": Array(indices)
	}
	var blob := JSON.stringify(doc).to_utf8_buffer()
	if blob.size() > 32 * 1024 * 1024:
		return {"error": "blob size"}
	# Persist these separate raw arrays alongside the exact JSON bytes.
	return {"geometry_blob": blob, "raw_start": a, "raw_finish": b, "raw_uv": c, "raw_indices": raw_indices,
		"scalar_bytes": width, "engine_version": Engine.get_version_info()}

static func fixture() -> void:
	var p := PackedVector3Array([Vector3(0,0,0), Vector3(0,1,0), Vector3(0.1,0,0)])
	var q := p.duplicate()
	q[1] = Vector3(0,2,0)
	var uv := PackedVector2Array([Vector2(0,0), Vector2(0,1), Vector2(1,0)])
	var ix := PackedInt32Array([0,1,2])
	var keys := [["p0","upper","0"],["p0","upper","1"],["p0","upper","2"]]
	var out := capture(p,q,uv,ix,keys,"half",0,1,"export-v1")
	assert(not out.has("error"))
	var parsed: Dictionary = JSON.parse_string(out.geometry_blob.get_string_from_utf8())
	var expected := "cdcccc3d" if out.scalar_bytes == 4 else "9a9999999999b93f"
	assert(parsed.start[2][0] == expected)
	assert(parsed.start[0][0] == ("00000000" if out.scalar_bytes == 4 else "0000000000000000"))
	assert(out.raw_start == p.to_byte_array())
	assert(out.raw_finish == q.to_byte_array())
	assert(out.raw_uv == uv.to_byte_array())
	assert(out.raw_indices.hex_encode() == "000000000100000002000000")
	assert(capture(p,q,uv,ix,keys,"half",0,1,"export-v1").geometry_blob == out.geometry_blob)
	assert(capture(p,q,uv,PackedInt32Array([0,1,3]),keys,"half",0,1,"export-v1").has("error"))
	assert(capture(p,q,uv,ix,keys,"half",0,2,"export-v1").has("error"))
