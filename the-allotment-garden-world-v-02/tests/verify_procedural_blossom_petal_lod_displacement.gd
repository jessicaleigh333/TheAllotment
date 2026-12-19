extends SceneTree
## Proposed regression for issue #61 comment 7845997803. Not executed in Godot.
const Refine := preload("res://assets/garden_art/procedural_blossom_petal_subdivision.gd")
const Audit := preload("res://assets/garden_art/procedural_blossom_petal_lod_displacement.gd")
const Bend := preload("res://assets/garden_art/procedural_blossom_petal_bend.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("verify")

func check(label: String, condition: bool) -> void:
	if not condition:
		failures += 1
		push_error(label)

func compare(a: Dictionary, b: Dictionary, lo: int, hi: int) -> Dictionary:
	return Audit.audit(a.vertices,a.uv,a.indices,b.vertices,b.uv,b.indices,lo,hi)

func verify() -> void:
	var length_m := 0.014
	var width_m := 0.011
	var cup_m := 0.001
	var flat: Array[Dictionary] = []
	var cupped: Array[Dictionary] = []
	var bent: Array[Dictionary] = []
	for level in range(6):
		var f := Refine.build(length_m,width_m,0.0,0.08,level)
		var c := Refine.build(length_m,width_m,cup_m,0.08,level)
		if f.get("ok") != true or c.get("ok") != true:
			check("build prerequisite",false)
			quit(1)
			return
		flat.append(f)
		cupped.append(c)
		var d := Bend.bend(c.vertices,c.normals,c.attachment_local,length_m,0.0,PI/3.0)
		if d.get("ok") != true:
			check("bend prerequisite",false)
			quit(1)
			return
		bent.append({"vertices":d.vertices,"uv":c.uv,"indices":c.indices})
	for lo in range(5):
		for hi in range(lo+1,6):
			var f := compare(flat[lo],flat[hi],lo,hi)
			check("flat no jump",f.get("ok")==true and f.get("max_displacement_m",INF)<1e-7)
			var c := compare(cupped[lo],cupped[hi],lo,hi)
			# z=4*cup*x^2 in normalized X. Largest coarse triangle X span is .5/2^lo.
			# Midpoint of that edge exists at every higher detail; maximum is cup*span^2.
			var expected := 0.25*cup_m/pow(4.0,lo)
			check("analytic cup jump",c.get("ok")==true and absf(c.get("max_displacement_m",INF)-expected)<1e-7)
			check("full corner coverage",c.get("corner_checks",-1)==30*(1<<(2*hi)))
			var d := compare(bent[lo],bent[hi],lo,hi)
			check("bent correspondence",d.get("ok")==true and is_finite(d.get("max_displacement_m",INF)))
	var moved: Dictionary = flat[2].duplicate(true)
	var v: PackedVector3Array = moved.vertices.duplicate()
	for i in range(v.size()):
		v[i] += Vector3(0,0,0.0002)
	moved.vertices = v
	var translation := compare(flat[0],moved,0,2)
	check("known translation",translation.get("ok")==true and absf(translation.get("max_displacement_m",INF)-0.0002)<1e-7)
	var bad: Dictionary = flat[1].duplicate(true)
	var uv: PackedVector2Array = bad.uv.duplicate()
	uv[0] += Vector2(0.01,0)
	bad.uv = uv
	check("changed UV rejected",compare(flat[0],bad,0,1).get("reason")=="material_coordinate_mismatch")
	bad = flat[1].duplicate(true)
	var ids: PackedInt32Array = bad.indices.duplicate()
	var first := ids[0]
	ids[0] = ids[1]
	ids[1] = first
	bad.indices = ids
	check("reordered triangle rejected",compare(flat[0],bad,0,1).get("reason")=="material_coordinate_mismatch")
	bad = flat[1].duplicate(true)
	v = bad.vertices.duplicate()
	v[0] = Vector3(NAN,0,0)
	bad.vertices = v
	check("nonfinite vertex rejected",compare(flat[0],bad,0,1).get("ok")==false)
	check("same level rejected",compare(flat[0],flat[0],0,0).get("ok")==false)
	check("coarsening rejected",compare(flat[2],flat[1],2,1).get("ok")==false)
	check("bad level rejected",compare(flat[0],flat[1],-1,1).get("ok")==false)
	if failures == 0:
		print("Petal LOD displacement candidate checks passed")
	quit(0 if failures == 0 else 1)
