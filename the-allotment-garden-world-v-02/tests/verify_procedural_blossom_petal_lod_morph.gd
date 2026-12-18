extends SceneTree
## Proposed fixture for issue #61 comment 7847578796; Godot not executed.
const Refine := preload("res://assets/garden_art/procedural_blossom_petal_subdivision.gd")
const Morph := preload("res://assets/garden_art/procedural_blossom_petal_lod_morph.gd")
const Audit := preload("res://assets/garden_art/procedural_blossom_petal_lod_displacement.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("verify")

func check(label: String, condition: bool) -> void:
	if not condition:
		failures += 1
		push_error(label)

func prepare(a: Dictionary, b: Dictionary, lo: int, hi: int) -> Dictionary:
	return Morph.prepare(a.vertices,a.uv,a.indices,b.vertices,b.uv,b.indices,lo,hi,1e-7)

func verify() -> void:
	var levels: Array[Dictionary] = []
	for level in range(6):
		var d := Refine.build(0.014,0.011,0.001,0.08,level)
		if d.get("ok") != true:
			check("prerequisite",false)
			quit(1)
			return
		levels.append(d)
	for lo in range(5):
		for hi in range(lo+1,6):
			var a := levels[lo]
			var b := levels[hi]
			var m := prepare(a,b,lo,hi)
			if m.get("ok") != true:
				check("prepare pair %d/%d" % [lo,hi],false)
				continue
			var start: PackedVector3Array = m.start
			var finish: PackedVector3Array = m.end
			check("same fine topology",m.indices == b.indices and m.uv == b.uv)
			check("same vertex count",start.size() == finish.size() and finish == b.vertices)
			var zero := Morph.sample(start,finish,0.0)
			var one := Morph.sample(start,finish,1.0)
			var half := Morph.sample(start,finish,0.5)
			check("exact endpoint samples",zero.get("positions") == start and one.get("positions") == finish)
			check("shared point join",m.get("max_join_m",INF) <= 1e-7)
			var coarse_shape := Audit.audit(a.vertices,a.uv,a.indices,start,m.uv,m.indices,lo,hi)
			check("coarse endpoint surface",coarse_shape.get("ok") == true and coarse_shape.get("max_displacement_m",INF) <= 1e-7)
			if half.get("ok") != true:
				check("half sample",false)
				continue
			var middle: PackedVector3Array = half.positions
			for i in range(start.size()):
				check("midpoint",middle[i].distance_to((start[i]+finish[i])*0.5) <= 1e-7)
			var max_step := 0.0
			for i in range(start.size()):
				max_step = maxf(max_step,start[i].distance_to(finish[i]))
			var expected := 0.00025/pow(4.0,lo)
			check("analytic cup displacement",absf(max_step-expected) <= 1e-7)
	var bad: Dictionary = levels[1].duplicate(true)
	var uv: PackedVector2Array = bad.uv
	uv[0] += Vector2(0.02,0)
	bad.uv = uv
	check("UV mismatch",prepare(levels[0],bad,0,1).get("reason") == "uv_mismatch")
	bad = levels[1].duplicate(true)
	var extra: PackedVector3Array = bad.vertices
	uv = bad.uv
	extra.append(Vector3.ZERO)
	uv.append(Vector2.ZERO)
	bad.vertices = extra
	bad.uv = uv
	check("unreferenced fine vertex",prepare(levels[0],bad,0,1).get("reason") == "unreferenced_vertex")
	var coarse: Dictionary = levels[0].duplicate(true)
	var cp: PackedVector3Array = coarse.vertices
	var cu: PackedVector2Array = coarse.uv
	var ci: PackedInt32Array = coarse.indices
	var duplicate_id := cp.size()
	cp.append(cp[0]+Vector3(0,0,0.001))
	cu.append(cu[0])
	ci[0] = duplicate_id
	coarse.vertices = cp
	coarse.uv = cu
	coarse.indices = ci
	check("inconsistent shared root",prepare(coarse,levels[1],0,1).get("reason") == "shared_vertex_disagreement")
	check("invalid blend",Morph.sample(levels[0].vertices,levels[0].vertices,NAN).get("ok") == false)
	check("out of range blend",Morph.sample(levels[0].vertices,levels[0].vertices,1.1).get("ok") == false)
	if failures == 0:
		print("Petal LOD morph candidate checks passed")
	quit(0 if failures == 0 else 1)
