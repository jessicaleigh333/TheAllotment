extends Node3D
## Bounded connected triangle basins, not a general fluid simulation.
const MAX_PONDS := 16
const MAX_TRIANGLES := 4096
const WATER := preload("res://features/garden_editor/terrain/pond.gdshader")
var sculpt
var records: Array = []
var regions: Dictionary = {}
var wet: Dictionary = {}
var wet_vertices: Dictionary = {}
var edge_triangles: Dictionary = {}
var links: Array = []
var last_error := ""

func configure(source) -> void:
	sculpt=source
	name="Ponds"
	for t in range(sculpt.faces.size()/3):
		links.append([])
		for k in range(3):
			var a: int=sculpt.faces[t*3+k]
			var b: int=sculpt.faces[t*3+(k+1)%3]
			var key:=Vector2i(mini(a,b),maxi(a,b))
			if edge_triangles.has(key):
				var other: int=edge_triangles[key]
				links[t].append([other,a,b])
				links[other].append([t,a,b])
			else: edge_triangles[key]=t

func _seed_triangle(point: Vector2, h: PackedFloat32Array) -> int:
	return sculpt.triangle_at(point)

func _calculate(record: Dictionary, h: PackedFloat32Array, contents: bool) -> Dictionary:
	var seed:=Vector2(record.seed[0],record.seed[1])
	var level: float=record.level
	if not is_finite(sculpt.height_for(seed,h)) or sculpt.height_for(seed,h)>=level-.00001: return _fail("Choose a basin floor below this water level.")
	var start:=_seed_triangle(seed,h)
	if start<0: return _fail("Choose a point inside your garden basin.")
	var queue: Array=[start]
	var seen: Dictionary={start:true}
	var triangles: Array=[]
	var polygons: Array=[]
	while not queue.is_empty():
		var t: int=queue.pop_back()
		var polygon: Array=[]
		for k in range(3):
			var i: int=sculpt.faces[t*3+k]
			polygon.append(Vector3(sculpt.points[i].x,h[i],sculpt.points[i].y))
		var clipped:=_clip(polygon,level)
		if clipped.size()<3: continue
		for v in clipped:
			var point:=Vector2(v.x,v.z)
			if not sculpt.fixed_adapter.contains(point,true): return _fail("Water would reach an edge or protected structure. Lower the level or close the basin.")
			if contents and not sculpt.protected.call(point): return _fail("Move contents, erase paths or step away before filling this basin.")
		for k in range(3):
			var i: int=sculpt.faces[t*3+k]
			if h[i]>=level-.00001: continue
			var r: int=i/(sculpt.arcs+1)
			var a: int=i%(sculpt.arcs+1)
			if r<3 or r>sculpt.rings-3 or a<2 or a>sculpt.arcs-2: return _fail("This level would spill outside the editable basin. Lower the water level.")
			if contents and not sculpt.allowed(i): return _fail("Water is too close to protected contents or paths.")
		triangles.append(t)
		polygons.append(clipped)
		if triangles.size()>MAX_TRIANGLES: return _fail("This basin exceeds the preview limit. Use a smaller contained basin.")
		for link in links[t]:
			if minf(h[link[1]],h[link[2]])>=level-.00001 or seen.has(link[0]): continue
			seen[link[0]]=true
			queue.append(link[0])
	if triangles.is_empty(): return _fail("The water level must be above the selected basin floor.")
	return {"triangles":triangles,"polygons":polygons}

func _clip(polygon: Array, level: float) -> Array:
	var result: Array=[]
	for k in range(polygon.size()):
		var a: Vector3=polygon[k]
		var b: Vector3=polygon[(k+1)%polygon.size()]
		var inside_a:=a.y<level-.00001
		var inside_b:=b.y<level-.00001
		if inside_a: result.append(a)
		if inside_a!=inside_b:
			result.append(a.lerp(b,(level-a.y)/(b.y-a.y)))
	return result

func _fail(message: String) -> Dictionary:
	last_error=message
	return {}

func at(point: Vector2) -> String:
	if records.is_empty(): return ""
	var t:=_seed_triangle(point,sculpt.heights)
	var id: String=wet.get(t,"")
	if id.is_empty(): return ""
	for record in records:
		if record.id==id and sculpt.sample_height(point)<float(record.level)-.00001: return id
	return ""

func preview(point: Vector2, level: float) -> Dictionary:
	last_error=""
	if not sculpt.can_edit() or sculpt.transaction: return _fail("Finish the current stroke first.")
	if not point.is_finite() or not is_finite(level) or level<=sculpt.MIN_HEIGHT or level>sculpt.MAX_HEIGHT: return _fail("Choose a finite water level within the terrain limits.")
	if not is_finite(sculpt.sample_height(point)) or sculpt.sample_height(point)>=level-.00001: return _fail("Choose a basin floor below the water level.")
	var id:=at(point)
	var record: Dictionary={"id":id,"seed":[point.x,point.y],"level":level}
	var region:=_calculate(record,sculpt.heights,false)
	# Current water itself is allowed when changing its level; content guards
	# are checked separately from the adapter's existing-water exclusion.
	if region.is_empty(): return {}
	for t in region.triangles:
		if wet.has(t) and wet[t]!=id: return _fail("This fill would join another pond. Drain it before reshaping connected basins.")
		for k in range(3):
			var i: int=sculpt.faces[t*3+k]
			if sculpt.heights[i]<level-.00001:
				if not sculpt.fixed_adapter.contains(sculpt.points[i],true) or not sculpt.protected.call(sculpt.points[i]): return _fail("Move contents, erase paths or step away before filling this basin.")
	if id.is_empty() and records.size()>=MAX_PONDS: return _fail("This garden has reached its pond limit.")
	return {"action":"fill","record":record,"region":region}

func apply_preview(proposal: Dictionary) -> bool:
	if proposal.get("action")=="drain": return drain(proposal.get("id",""))
	var record: Dictionary=proposal.get("record",{})
	if record.is_empty(): return false
	var fresh:=preview(Vector2(record.seed[0],record.seed[1]),float(record.level))
	if fresh.is_empty(): return false
	if not sculpt.begin_stroke(): return false
	record=fresh.record.duplicate(true)
	if record.id.is_empty(): record.id=Crypto.new().generate_random_bytes(16).hex_encode()
	var replaced:=false
	for i in range(records.size()):
		if records[i].id==record.id:
			records[i]=record
			replaced=true
	if not replaced: records.append(record)
	sculpt.dirty=true
	return sculpt.commit_stroke()

func drain(id: String) -> bool:
	if not sculpt.can_edit() or sculpt.transaction: return false
	for i in range(records.size()):
		if records[i].id!=id: continue
		if not sculpt.begin_stroke(): return false
		records.remove_at(i)
		sculpt.dirty=true
		return sculpt.commit_stroke()
	last_error="Select an existing pond to drain."
	return false

func validate(value: Variant, heights: PackedFloat32Array) -> bool:
	if not value is Array or value.size()>MAX_PONDS: return false
	var ids: Dictionary={}
	var taken: Dictionary={}
	for record in value:
		if not record is Dictionary or not record.get("id") is String or record.id.length()!=32 or not record.id.is_valid_hex_number(false) or ids.has(record.id): return false
		if not record.get("seed") is Array or record.seed.size()!=2: return false
		for number in record.seed+[record.get("level")]:
			if not (number is int or number is float) or not is_finite(float(number)): return false
		if record.level<=sculpt.MIN_HEIGHT or record.level>sculpt.MAX_HEIGHT: return false
		var region:=_calculate(record,heights,false)
		if region.is_empty(): return false
		for t in region.triangles:
			if taken.has(t): return false
			taken[t]=true
		ids[record.id]=true
	return true

func restore(value: Array) -> void:
	records=value.duplicate(true)
	rebuild()

func rebuild() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	regions.clear(); wet.clear(); wet_vertices.clear()
	for record in records:
		var region:=_calculate(record,sculpt.heights,false)
		if region.is_empty(): continue
		regions[record.id]=region
		for t in region.triangles:
			wet[t]=record.id
			for k in range(3): wet_vertices[sculpt.faces[t*3+k]]=true
		var model:=MeshInstance3D.new()
		model.name="Pond_"+record.id
		model.mesh=mesh_for(region,record.level)
		model.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var material:=ShaderMaterial.new()
		material.shader=WATER
		var config:=ConfigFile.new()
		config.load("user://title_settings.cfg")
		material.set_shader_parameter("motion",0.0 if config.get_value("title","reduced_motion",false) else 1.0)
		model.material_override=material
		add_child(model)

func mesh_for(region: Dictionary, level: float) -> ArrayMesh:
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for polygon in region.polygons:
		for i in range(1,polygon.size()-1):
			for k in [0,i,i+1]:
				var v: Vector3=polygon[k]
				surface.set_normal(Vector3.UP)
				surface.set_uv(Vector2(v.x,v.z))
				surface.set_color(Color(clampf((level-v.y)/1.5,0,1),0,0,1))
				surface.add_vertex(Vector3(v.x,level+.006,v.z))
	return surface.commit()

func blocks_vertex(i: int) -> bool:
	if wet_vertices.has(i): return true
	for j in sculpt.neighbors[i]:
		if wet_vertices.has(j): return true
	return false

func record_by_id(id: String) -> Dictionary:
	for record in records:
		if record.id==id: return record
	return {}

func history_allowed(candidate: Array, heights: PackedFloat32Array) -> bool:
	for record in candidate:
		if record==record_by_id(record.id): continue
		var region:=_calculate(record,heights,false)
		if region.is_empty(): return false
		for t in region.triangles:
			for k in range(3):
				var i: int=sculpt.faces[t*3+k]
				if heights[i]<float(record.level)-.00001 and not sculpt.protected.call(sculpt.points[i]):
					last_error="Move contents or step away before restoring water with Undo/Redo."
					return false
	return true
