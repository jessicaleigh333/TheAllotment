extends SceneTree
## Proposed regression for #61 comment 7844256139. Godot execution pending.
const Remap := preload("res://assets/garden_art/procedural_blossom_petal_attachment_remap.gd")
const Refine := preload("res://assets/garden_art/procedural_blossom_petal_subdivision.gd")
const Bend := preload("res://assets/garden_art/procedural_blossom_petal_bend.gd")
const Contact := preload("res://assets/garden_art/procedural_organ_hair_contact_audit.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("verify")

func check(label: String, condition: bool) -> void:
	if not condition:
		failures += 1
		push_error(label)

func uv_at(mesh: Dictionary, face: int, w: PackedFloat64Array) -> Vector2:
	var ids: PackedInt32Array = mesh.indices
	var uv: PackedVector2Array = mesh.uv
	return uv[ids[3*face]]*w[0]+uv[ids[3*face+1]]*w[1]+uv[ids[3*face+2]]*w[2]

func verify() -> void:
	var meshes: Array[Dictionary] = []
	for level in range(6):
		var mesh := Refine.build(0.014,0.011,0.001,0.08,level)
		check("refinement valid",mesh.get("ok")==true)
		if mesh.get("ok")!=true:
			quit(1)
			return
		meshes.append(mesh)
	var samples := [
		PackedFloat64Array([0.75,0.125,0.125]),
		PackedFloat64Array([0.125,0.75,0.125]),
		PackedFloat64Array([0.125,0.125,0.75]),
		PackedFloat64Array([0.25,0.375,0.375]),
		PackedFloat64Array([0.5,0.5,0.0]),
		PackedFloat64Array([0.0,0.5,0.5]),
		PackedFloat64Array([0.5,0.0,0.5]),
		PackedFloat64Array([1.0,0.0,0.0]),
		PackedFloat64Array([0.0,1.0,0.0]),
		PackedFloat64Array([0.0,0.0,1.0]),
		PackedFloat64Array([0.2,0.3,0.5])]
	var expected_children := [0,1,2,3,0,1,0,0,1,2,2]
	for face in range(10):
		for s in range(samples.size()):
			var w: PackedFloat64Array = samples[s]
			for level in range(6):
				var result := Remap.remap(face,w,0,level)
				check("valid mapping",result.get("ok")==true)
				if result.get("ok")!=true:
					continue
				var target: int = result.triangle_id
				var rw: PackedFloat64Array = result.barycentric
				var ids: PackedInt32Array = meshes[level].indices
				check("valid ordinal",target>=0 and 3*target+2<ids.size())
				if target<0 or 3*target+2>=ids.size():
					continue
				check("material UV parity",uv_at(meshes[0],face,w).distance_to(uv_at(meshes[level],target,rw))<1e-6)
				if level==0:
					check("identity face",target==face)
				if level==1:
					check("child order",target==4*face+int(expected_children[s]))
				if level==5:
					var intermediate := Remap.remap(face,w,0,3)
					if intermediate.get("ok")==true:
						var staged := Remap.remap(intermediate.triangle_id,intermediate.barycentric,3,5)
						check("staged mapping valid",staged.get("ok")==true)
						if staged.get("ok")==true:
							# Boundary ties may be sensitive to floating-point normalization.
							check("staged UV parity",uv_at(meshes[5],staged.triangle_id,staged.barycentric).distance_to(uv_at(meshes[5],target,rw))<1e-6)
	# Adjacent original faces share edge [center, vertex 2], with reversed local slots.
	var left := Remap.remap(0,PackedFloat64Array([0.375,0.0,0.625]),0,5)
	var right := Remap.remap(1,PackedFloat64Array([0.375,0.625,0.0]),0,5)
	check("adjacent mappings valid",left.get("ok")==true and right.get("ok")==true)
	if left.get("ok")==true and right.get("ok")==true:
		check("shared edge UV parity",uv_at(meshes[5],left.triangle_id,left.barycentric).distance_to(uv_at(meshes[5],right.triangle_id,right.barycentric))<1e-6)
	# Reconstruct one material root against actual cupped/bent target vertices.
	var mesh: Dictionary = meshes[3]
	var bent := Bend.bend(mesh.vertices,mesh.normals,mesh.attachment_local,0.014,0.5,PI/3.0)
	var mapped := Remap.remap(4,PackedFloat64Array([0.25,0.375,0.375]),0,3)
	check("bend and map valid",bent.get("ok")==true and mapped.get("ok")==true)
	if bent.get("ok")==true and mapped.get("ok")==true:
		var ids: PackedInt32Array = mesh.indices
		var v: PackedVector3Array = bent.vertices
		var n: PackedVector3Array = bent.normals
		var t: int = mapped.triangle_id
		var w: PackedFloat64Array = mapped.barycentric
		var a := ids[3*t]
		var b := ids[3*t+1]
		var c := ids[3*t+2]
		var p := v[a]*w[0]+v[b]*w[1]+v[c]*w[2]
		var direction := (n[a]*w[0]+n[b]*w[1]+n[c]*w[2]).normalized()
		var audit := Contact.audit(v,n,ids,PackedVector3Array([p]),PackedVector3Array([direction]),PackedInt32Array([t]))
		check("actual target root contact",audit.get("ok")==true)
	var good := PackedFloat64Array([0.25,0.25,0.5])
	check("invalid face",Remap.remap(10,good,0,1).get("ok")==false)
	check("invalid negative face",Remap.remap(-1,good,0,1).get("ok")==false)
	check("coarsening rejected",Remap.remap(0,good,1,0).get("ok")==false)
	check("level cap",Remap.remap(0,good,0,6).get("ok")==false)
	for bad in [PackedFloat64Array([NAN,0.0,1.0]),PackedFloat64Array([-0.1,0.5,0.6]),PackedFloat64Array([0.1,0.1,0.1]),PackedFloat64Array([1.0])]:
		check("bad weights rejected",Remap.remap(0,bad,0,5).get("ok")==false)
	if failures==0:
		print("Petal attachment remap candidate checks passed")
	quit(0 if failures==0 else 1)
