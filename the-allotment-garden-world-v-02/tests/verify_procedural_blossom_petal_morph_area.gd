extends SceneTree
## Proposed Godot fixture for #61 comment 7849117115; not executed.
const Gate := preload("res://assets/garden_art/procedural_blossom_petal_morph_area.gd")
const Refine := preload("res://assets/garden_art/procedural_blossom_petal_subdivision.gd")
const Morph := preload("res://assets/garden_art/procedural_blossom_petal_lod_morph.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("verify")

func check(label: String, condition: bool) -> void:
	if not condition:
		failures += 1
		push_error(label)

func verify() -> void:
	var start := PackedVector3Array([Vector3.ZERO,Vector3.RIGHT,Vector3.UP])
	var indices := PackedInt32Array([0,1,2])
	var same := Gate.audit(start,start,indices,1e-9,1e-9)
	check("unchanged",same.get("ok") == true and same.get("passes_projected_gate") == true and absf(same.get("min_projected_double_area_m2",INF)-1.0) < 1e-6)
	var stretch := PackedVector3Array([Vector3.ZERO,2*Vector3.RIGHT,3*Vector3.UP])
	check("positive stretch",Gate.audit(start,stretch,indices,1e-9,1e-9).get("passes_projected_gate") == true)
	var collapse := PackedVector3Array([Vector3.ZERO,-Vector3.RIGHT,-Vector3.UP])
	var mid := Gate.audit(start,collapse,indices,1e-9,1e-9)
	check("interior collapse",mid.get("ok") == true and mid.get("passes_projected_gate") == false and absf(mid.get("alpha",INF)-0.5) < 1e-6)
	var hidden := PackedVector3Array([Vector3.ZERO,-1.2*Vector3.RIGHT,-1.8*Vector3.UP])
	var h := Gate.audit(start,hidden,indices,1e-9,1e-9)
	check("hidden sign reversal",h.get("ok") == true and h.get("passes_projected_gate") == false and h.get("min_projected_double_area_m2",INF) < 0.0 and h.get("alpha",INF) > 0.25 and h.get("alpha",INF) < 0.5)
	for t in [0.0,0.25,0.5,0.75,1.0]:
		check("quarter samples all positive",(1.0-2.2*t)*(1.0-2.8*t)>0.0)
	var rotate := PackedVector3Array([Vector3.ZERO,Vector3.RIGHT,Vector3.BACK])
	check("conservative rotating normal review",Gate.audit(start,rotate,indices,1e-9,1e-9).get("passes_projected_gate") == false)
	check("bad index",Gate.audit(start,start,PackedInt32Array([0,1,3]),1e-9,1e-9).get("ok") == false)
	check("repeated index",Gate.audit(start,start,PackedInt32Array([0,1,1]),1e-9,1e-9).get("ok") == false)
	check("zero area threshold",Gate.audit(start,start,indices,0.0,1e-9).get("ok") == false)
	var nonfinite := start.duplicate()
	nonfinite[2] = Vector3(NAN,0,0)
	check("nonfinite",Gate.audit(start,nonfinite,indices,1e-9,1e-9).get("ok") == false)
	var q := Gate.projected_min(1.0,-5.0,6.0)
	check("analytic minimum",q.get("ok") == true and absf(q.get("min_m2",INF)+1.0/24.0) < 1e-12 and absf(q.get("alpha",INF)-5.0/12.0) < 1e-12)
	var levels: Array[Dictionary] = []
	for level in range(6):
		var d := Refine.build(0.014,0.011,0.001,0.08,level)
		if d.get("ok") != true:
			check("subdivision prerequisite",false)
			quit(1)
			return
		levels.append(d)
	for lo in range(5):
		for hi in range(lo+1,6):
			var a := levels[lo]
			var b := levels[hi]
			var m := Morph.prepare(a.vertices,a.uv,a.indices,b.vertices,b.uv,b.indices,lo,hi,1e-7)
			if m.get("ok") != true:
				check("morph prerequisite %d/%d" % [lo,hi],false)
				continue
			var g := Gate.audit(m.start,m.end,m.indices,1e-12,1e-12)
			check("cup pair %d/%d" % [lo,hi],g.get("ok") == true and g.get("passes_projected_gate") == true and g.get("face_count") == m.indices.size()/3.0)
	if failures == 0:
		print("Petal morph projected-area candidate checks passed")
	quit(0 if failures == 0 else 1)
