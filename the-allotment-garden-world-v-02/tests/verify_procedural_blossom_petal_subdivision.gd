extends SceneTree
## Proposed regression for #61 comment 7842531475. Not executed in Godot.
const Refine := preload("res://assets/garden_art/procedural_blossom_petal_subdivision.gd")
const Original := preload("res://assets/garden_art/procedural_blossom_petal_mesh.gd")
const Bend := preload("res://assets/garden_art/procedural_blossom_petal_bend.gd")
const Validator := preload("res://assets/garden_art/procedural_mesh_validator.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("verify")

func check(label: String, condition: bool) -> void:
	if not condition:
		failures += 1
		push_error(label)

func verify() -> void:
	var length_m := 0.014
	var width_m := 0.011
	var cup_m := 0.001
	var coarse := Original.build(length_m,width_m,cup_m,0.08)
	check("coarse reference exists",not coarse.is_empty())
	if coarse.is_empty():
		quit(1)
		return
	var old: Array = coarse.mesh.surface_get_arrays(0)
	var expected_v := [11,31,101,361,1361,5281]
	var expected_f := [10,40,160,640,2560,10240]
	for level in range(6):
		var result := Refine.build(length_m,width_m,cup_m,0.08,level)
		check("valid level",result.get("ok") == true)
		if result.get("ok") != true:
			continue
		var v: PackedVector3Array = result.vertices
		var n: PackedVector3Array = result.normals
		var uv: PackedVector2Array = result.uv
		var ids: PackedInt32Array = result.indices
		check("expected counts",v.size() == expected_v[level] and ids.size() == 3*expected_f[level] and n.size() == v.size() and uv.size() == v.size())
		check("attachment",result.attachment_local.distance_to(coarse.attachment_local) < 1e-7)
		for i in range(11):
			check("original vertex retained",v[i].distance_to(old[Mesh.ARRAY_VERTEX][i]) < 1e-7)
			check("original UV retained",uv[i].distance_to(old[Mesh.ARRAY_TEX_UV][i]) < 1e-6)
		if level == 0:
			check("original indices retained",ids == old[Mesh.ARRAY_INDEX])
		for i in range(v.size()):
			var q := v[i]
			check("analytic cup",absf(q.z-4.0*cup_m*pow(q.x/width_m,2)) < 1e-7)
			check("normal",absf(n[i].length()-1.0)<1e-5 and n[i].z>0.0)
			check("UV domain",uv[i].x>=0.0 and uv[i].x<=1.0 and uv[i].y>=0.0 and uv[i].y<=1.0)
		var edges := {}
		for t in range(0,ids.size(),3):
			var a := ids[t]
			var b := ids[t+1]
			var c := ids[t+2]
			check("valid index range",mini(a,mini(b,c))>=0 and maxi(a,maxi(b,c))<v.size())
			if mini(a,mini(b,c))<0 or maxi(a,maxi(b,c))>=v.size():
				continue
			check("clockwise nondegenerate",(v[b]-v[a]).cross(v[c]-v[a]).z<0.0)
			for pair in [Vector2i(a,b),Vector2i(b,c),Vector2i(c,a)]:
				var key := Vector2i(mini(pair.x,pair.y),maxi(pair.x,pair.y))
				edges[key] = int(edges.get(key,0))+1
		var boundary := 0
		for count in edges.values():
			check("edge incidence",count==1 or count==2)
			if count == 1:
				boundary += 1
		check("boundary count",boundary == 10*(1<<level))
		check("Euler disk",v.size()-edges.size()+expected_f[level]==1)
		var bent := Bend.bend(v,n,result.attachment_local,length_m,0.0,PI/2.0)
		check("bend compatible",bent.get("ok")==true)
		if bent.get("ok")==true:
			check("fixed attachment",bent.vertices[1].distance_to(result.attachment_local)<1e-7)
			var arrays: Array = []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = bent.vertices
			arrays[Mesh.ARRAY_NORMAL] = bent.normals
			arrays[Mesh.ARRAY_TEX_UV] = uv
			arrays[Mesh.ARRAY_INDEX] = ids
			check("existing mesh health gate",Validator.validate_surface(arrays,10.0).is_empty())
	var flat := Refine.build(length_m,width_m,0.0,0.2,2)
	check("flat built",flat.get("ok")==true)
	if flat.get("ok")==true:
		for normal in flat.normals:
			check("flat normals",normal == Vector3.BACK)
	var first := Refine.build(length_m,width_m,cup_m,0.08,3)
	Refine.build(length_m,width_m,0.0,0.0,1)
	check("repeat deterministic",first == Refine.build(length_m,width_m,cup_m,0.08,3))
	for bad in [-1,6]:
		check("level rejected",Refine.build(length_m,width_m,cup_m,0.08,bad).get("ok")==false)
	check("nonfinite rejected",Refine.build(NAN,width_m,cup_m,0.08,0).get("ok")==false)
	check("size rejected",Refine.build(length_m,0.0,cup_m,0.08,0).get("ok")==false)
	check("cup rejected",Refine.build(length_m,width_m,2.0*length_m,0.08,0).get("ok")==false)
	check("notch rejected",Refine.build(length_m,width_m,cup_m,0.3,0).get("ok")==false)
	if failures == 0:
		print("Petal subdivision candidate checks passed")
	quit(0 if failures == 0 else 1)
