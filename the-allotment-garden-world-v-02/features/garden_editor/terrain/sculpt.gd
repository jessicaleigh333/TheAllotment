extends Node
## The existing WedgeGround, subdivided in its original annular coordinates.
## Metres, local-only authority, fixed boundary, bounded walkable grades.
signal changed
const MAX_HEIGHT := 8.0
const MIN_HEIGHT := -1.5
const MAX_GRADE := 0.60
const HISTORY := 32
var ponds
var before_ponds: Array = []
var garden: Node3D
var lawn: MeshInstance3D
var adapter
var fixed_adapter
var store
var points := PackedVector2Array()
var heights := PackedFloat32Array()
var baseline := PackedFloat32Array()
var faces := PackedInt32Array()
var neighbors: Array = []
var protected: Callable
var rings := 0
var arcs := 0
var source_vertices := PackedVector3Array()
var undo_stack: Array = []
var redo_stack: Array = []
var before := PackedFloat32Array()
var transaction := false
var last_error := ""
var dirty := false
var enabled := false
var signature := ""

func configure(target: Node3D, terrain, covers) -> void:
	garden = target
	adapter = terrain
	store = covers
	fixed_adapter = preload("res://features/garden_editor/ground_cover/terrain_adapter.gd").new()
	fixed_adapter.from_garden(garden,true)
	lawn = garden.get_node("WedgeGround")
	source_vertices = lawn.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	arcs = source_vertices.size()/6
	rings = ceili(source_vertices[0].distance_to(source_vertices[2]))
	for r in range(rings+1):
		for a in range(arcs+1):
			var inner := source_vertices[a*6] if a<arcs else source_vertices[(arcs-1)*6+4]
			var outer := source_vertices[a*6+2] if a<arcs else source_vertices[(arcs-1)*6+1]
			var v := inner.lerp(outer,float(r)/rings)
			points.append(Vector2(v.x,v.z))
			baseline.append(v.y)
			neighbors.append([])
	heights = baseline.duplicate()
	for r in range(rings):
		for a in range(arcs):
			var i := r*(arcs+1)+a
			for v in [i,i+arcs+2,i+arcs+1,i,i+1,i+arcs+2]: faces.append(v)
	for t in range(0,faces.size(),3):
		for k in range(3):
			var i := faces[t+k]
			var j := faces[t+(k+1)%3]
			if j not in neighbors[i]: neighbors[i].append(j)
			if i not in neighbors[j]: neighbors[j].append(i)
	signature = str(source_vertices).sha256_text()
	garden.set_meta("terrain_sculpt",self)
	ponds=preload("res://features/garden_editor/terrain/ponds.gd").new()
	ponds.configure(self)
	garden.add_child(ponds)

func can_edit() -> bool:
	return store.can_edit() and (protected.is_valid())

func allowed(i: int) -> bool:
	if ponds!=null and ponds.blocks_vertex(i): return false
	var r := i/(arcs+1)
	var a := i%(arcs+1)
	if r<3 or r>rings-3 or a<2 or a>arcs-2: return false
	# Keep a full one-ring halo around protected content, paths and boundaries.
	if not _point_allowed(points[i]): return false
	for j in neighbors[i]:
		if not _point_allowed(points[j]): return false
	return true

func _point_allowed(p: Vector2) -> bool:
	return fixed_adapter.contains(p) and protected.call(p)

func begin_stroke() -> bool:
	if not can_edit():
		last_error = "This garden is read-only or its saved landscaping is unavailable."
		return false
	if transaction: return true
	before = heights.duplicate()
	before_ponds = ponds.records.duplicate(true)
	last_error = ""
	transaction = true
	return true

func dab(center: Vector2, radius: float, strength: float, seconds: float, mode: String, level: float) -> int:
	if not transaction or not can_edit(): return 0
	if not center.is_finite() or not is_finite(radius) or not is_finite(strength) or not is_finite(seconds) or not is_finite(level): return 0
	if mode not in ["raise","lower","smooth","level","dig"]: return 0
	radius = clampf(radius,1.0,12.0)
	var amount := clampf(strength,0.05,2.0)*clampf(seconds,0,0.1)
	var next := heights.duplicate()
	var count := 0
	var blocked := false
	for i in range(points.size()):
		var distance := points[i].distance_to(center)
		if distance>=radius: continue
		if not allowed(i):
			blocked = true
			continue
		var weight := smoothstep(1.0,0.0,distance/radius)
		var value := heights[i]
		match mode:
			"raise": value += amount*weight
			"lower": value -= amount*weight
			"dig": value = move_toward(value,minf(value,clampf(level,MIN_HEIGHT,MAX_HEIGHT)),amount*weight)
			"level": value = move_toward(value,clampf(level,MIN_HEIGHT,MAX_HEIGHT),amount*weight)
			"smooth":
				var average := 0.0
				for j in neighbors[i]: average += heights[j]
				value = lerpf(value,average/neighbors[i].size(),minf(1,amount*weight*3))
		next[i] = clampf(value,MIN_HEIGHT,MAX_HEIGHT)
	# Two monotone passes keep every edge within the grade limit. Each pass
	# aggregates ALL neighbor constraints before clamping (never one at a time).
	var raised := heights.duplicate()
	for i in range(points.size()):
		if next[i]<=heights[i]: continue
		var ceiling := MAX_HEIGHT
		for j in neighbors[i]: ceiling=minf(ceiling,heights[j]+points[i].distance_to(points[j])*MAX_GRADE)
		raised[i]=maxf(heights[i],minf(next[i],ceiling))
	var result := raised.duplicate()
	for i in range(points.size()):
		if next[i]>=heights[i]: continue
		var floor_height := MIN_HEIGHT
		for j in neighbors[i]: floor_height=maxf(floor_height,raised[j]-points[i].distance_to(points[j])*MAX_GRADE)
		result[i]=minf(raised[i],maxf(next[i],floor_height))
	for i in range(points.size()):
		if not is_equal_approx(result[i],heights[i]): count+=1
	next=result
	heights = next
	dirty = dirty or count>0
	last_error = "Protected edge, path or occupied footprint: move/retrieve contents before regrading." if blocked else ("Grade or elevation limit reached." if count==0 else "")
	return count

func commit_stroke() -> bool:
	if not transaction: return false
	transaction = false
	if before==heights and before_ponds==ponds.records: return false
	undo_stack.append([before,heights.duplicate(),before_ponds,ponds.records.duplicate(true)])
	if undo_stack.size()>HISTORY: undo_stack.pop_front()
	redo_stack.clear()
	flush()
	changed.emit()
	return true

func cancel_stroke() -> void:
	if not transaction: return
	heights = before.duplicate()
	ponds.restore(before_ponds)
	transaction = false
	dirty = true
	flush()

func undo() -> void:
	if not can_edit() or transaction or undo_stack.is_empty(): return
	if not _history_allowed(undo_stack[-1][0],undo_stack[-1][2]): return
	var entry = undo_stack.pop_back()
	redo_stack.append(entry)
	heights = entry[0].duplicate()
	ponds.restore(entry[2])
	dirty = true
	flush()
	changed.emit()

func redo() -> void:
	if not can_edit() or transaction or redo_stack.is_empty(): return
	if not _history_allowed(redo_stack[-1][1],redo_stack[-1][3]): return
	var entry = redo_stack.pop_back()
	undo_stack.append(entry)
	heights = entry[1].duplicate()
	ponds.restore(entry[3])
	dirty = true
	flush()
	changed.emit()

func _history_allowed(candidate: PackedFloat32Array, water: Array) -> bool:
	if not ponds.validate(water,candidate) or not ponds.history_allowed(water,candidate):
		last_error="This history entry cannot contain its saved water safely."
		return false
	for i in range(heights.size()):
		if not is_equal_approx(heights[i],candidate[i]) and not allowed(i):
			last_error="Move/retrieve contents or erase paths before undoing terrain beneath them."
			return false
	last_error=""
	return true

func snapshot() -> Dictionary:
	return {"version":1,"geometry":signature,"heights":Array(heights),"ponds":ponds.records.duplicate(true)} if enabled else {}

func validate(value: Variant) -> bool:
	if not value is Dictionary: return false
	if value.is_empty(): return true
	if value.get("version")!=1 or value.get("geometry")!=signature: return false
	var raw = value.get("heights")
	if not raw is Array or raw.size()!=points.size(): return false
	for i in range(raw.size()):
		if not (raw[i] is float or raw[i] is int) or not is_finite(float(raw[i])) or raw[i]<MIN_HEIGHT or raw[i]>MAX_HEIGHT: return false
		var r := i/(arcs+1)
		var a := i%(arcs+1)
		if (r<3 or r>rings-3 or a<2 or a>arcs-2) and absf(raw[i]-baseline[i])>.00001: return false
		for j in neighbors[i]:
			if absf(float(raw[i])-float(raw[j]))>points[i].distance_to(points[j])*MAX_GRADE+.00001: return false
	return ponds.validate(value.get("ponds",[]),PackedFloat32Array(raw))

func restore(value: Dictionary) -> void:
	# Called only after the complete landscaping snapshot has been validated.
	heights = baseline.duplicate() if value.is_empty() else PackedFloat32Array(value.heights)
	ponds.restore(value.get("ponds",[]))
	undo_stack.clear()
	redo_stack.clear()
	if not value.is_empty() or enabled:
		dirty = true
		flush()

func flush() -> void:
	if not dirty: return
	dirty = false
	enabled = true
	var vertices := PackedVector3Array()
	for i in faces: vertices.append(Vector3(points[i].x,heights[i],points[i].y))
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v in vertices: surface.add_vertex(v)
	surface.index()
	surface.generate_normals()
	lawn.mesh = surface.commit()
	var collision := lawn.get_node("PlayerCollision").get_child(0) as CollisionShape3D if lawn.has_node("PlayerCollision") else null
	if collision!=null:
		var shape := ConcavePolygonShape3D.new()
		shape.set_faces(vertices)
		shape.backface_collision = true
		collision.shape = shape
	_remove_underfloor()
	# Every adapter refers to this shared node; geometry and sampled heights agree.
	adapter.refresh_sculpt_triangles(vertices)
	ponds.rebuild()

func _remove_underfloor() -> void:
	var ground := garden.get_parent().get_node_or_null("NeighborhoodGround") as MeshInstance3D
	if ground==null or ground.has_meta("sculpt_underfloor"): return
	ground.set_meta("sculpt_underfloor",true)
	# Keep the exact polygon perimeter of all nine gardens. The flat backdrop
	# only needs a central disc and outer skirt; gardens supply their own floors.
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_normal(Vector3.UP)
	var top: float = ground.mesh.height*.5
	for g in garden.get_parent().get_children():
		if not g is Node3D or not g.has_node("WedgeGround"): continue
		var raw: PackedVector3Array = source_vertices
		for a in range(arcs):
			var ia: Vector3 = ground.to_local(g.to_global(Vector3(raw[a*6].x,0,raw[a*6].z)))
			var ib: Vector3 = ground.to_local(g.to_global(Vector3(raw[a*6+4].x,0,raw[a*6+4].z)))
			var oa: Vector3 = ground.to_local(g.to_global(Vector3(raw[a*6+2].x,0,raw[a*6+2].z)))
			var ob: Vector3 = ground.to_local(g.to_global(Vector3(raw[a*6+1].x,0,raw[a*6+1].z)))
			ia.y=top; ib.y=top; oa.y=top; ob.y=top
			var ea: Vector3 = Vector3(oa.x,0,oa.z).normalized()*ground.mesh.top_radius
			var eb: Vector3 = Vector3(ob.x,0,ob.z).normalized()*ground.mesh.top_radius
			ea.y=top; eb.y=top
			for v in [Vector3(0,top,0),ib,ia,oa,eb,ea,oa,ob,eb]: surface.add_vertex(v)
	ground.mesh = surface.commit()
	var collider := ground.get_node("PlayerCollision").get_child(0) as CollisionShape3D if ground.has_node("PlayerCollision") else null
	if collider!=null:
		collider.shape = ground.mesh.create_trimesh_shape()
		collider.shape.backface_collision=true

func sample_height(p: Vector2) -> float:
	return height_for(p,heights)

func height_for(p: Vector2, values: PackedFloat32Array) -> float:
	var t:=triangle_at(p)
	if t<0: return NAN
	var i:=faces[t*3]; var j:=faces[t*3+1]; var k:=faces[t*3+2]
	var b:=points[j]-points[i]; var c:=points[k]-points[i]; var d:=p-points[i]
	var det:=b.cross(c)
	var u:=d.cross(c)/det; var v:=b.cross(d)/det
	return values[i]*(1-u-v)+values[j]*u+values[k]*v

func triangle_at(p: Vector2) -> int:
	if not p.is_finite(): return -1
	var first := atan2(source_vertices[0].x,source_vertices[0].z)
	var last := atan2(source_vertices[(arcs-1)*6+4].x,source_vertices[(arcs-1)*6+4].z)
	var step := (last-first)/arcs
	var angle := atan2(p.x,p.y)
	if angle<first or angle>last: return -1
	var a := clampi(floori((angle-first)/step),0,arcs-1)
	var correction := cos(step*.5)/cos(angle-(first+(a+.5)*step))
	var inner := Vector2(source_vertices[0].x,source_vertices[0].z).length()*correction
	var outer := Vector2(source_vertices[2].x,source_vertices[2].z).length()*correction
	var ratio := (p.length()-inner)/(outer-inner)
	if ratio<-.000001 or ratio>1.000001: return -1
	var r := clampi(floori(ratio*rings),0,rings-1)
	var t := (r*arcs+a)*6
	for start in [t,t+3]:
		var i := faces[start]; var j := faces[start+1]; var k := faces[start+2]
		var b := points[j]-points[i]; var c := points[k]-points[i]; var d := p-points[i]
		var det := b.cross(c)
		var u := d.cross(c)/det; var v := b.cross(d)/det
		if u>=-.00001 and v>=-.00001 and u+v<=1.00001:
			return start/3
	return -1
