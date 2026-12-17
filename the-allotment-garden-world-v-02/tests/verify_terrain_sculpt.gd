extends SceneTree
const Profiles := preload("res://features/profiles/local_profiles.gd")
const Adapter := preload("res://features/garden_editor/ground_cover/terrain_adapter.gd")
var world
var session
var sculpt

func _initialize() -> void: call_deferred("verify")

func stroke(p: Vector2, tool: String, ticks: int, radius: float=5, strength: float=2, level: float=.1) -> void:
	assert(sculpt.begin_stroke())
	for i in range(ticks): sculpt.dab(p,radius,strength,.1,tool,level)
	sculpt.commit_stroke()

func verify() -> void:
	if "--terrain-restart-read" in OS.get_cmdline_user_args():
		await restart_read()
		return
	assert(not Profiles.new().create("Terrain fixture").is_empty())
	world=load("res://main.tscn").instantiate()
	root.add_child(world)
	await process_frame
	var original_neighbor = world.get_node("Garden_02/WedgeGround").mesh
	var placement = world.market_garden
	# This adapter predates the editor and must observe its live geometry later.
	var prior_adapter = placement.terrains.garden
	assert(placement.begin("bench","garden"))
	assert(placement.place_at(Vector2(10,70)))
	placement.finish()
	world.ensure_ground_editor()
	session=world.ground_editor_session
	sculpt=session.sculpt
	assert(sculpt.points.size()>7000)
	assert(sculpt.can_edit())
	var initial: PackedFloat32Array=sculpt.heights.duplicate()
	var flat: Dictionary=session.store.snapshot()
	assert(flat.terrain.is_empty())
	# A saved object present at configuration must unblock after retrieval.
	assert(placement.store.retrieve(0))
	placement.reload_items()
	stroke(Vector2(10,70),"raise",3,4)
	assert(sculpt.sample_height(Vector2(10,70))>.2)
	sculpt.undo()
	assert(sculpt.heights==initial)
	var center:=Vector2(0,90)
	var started:=Time.get_ticks_usec()
	stroke(center,"raise",40)
	var elapsed:=Time.get_ticks_usec()-started
	assert(sculpt.sample_height(center)>2)
	assert(sculpt.validate(sculpt.snapshot()))
	assert(is_equal_approx(prior_adapter.sample_height(center),sculpt.sample_height(center)))
	# Full triangle picking agrees with shared height sampling.
	world.focus=Vector3(0,0,90)
	world.distance=35
	world.pitch=1.15
	world.orbit=.2
	world._update_camera()
	world.camera.force_update_transform()
	var hit = prior_adapter.pick(world.camera,world.camera.unproject_position(Vector3(0,sculpt.sample_height(center),90)))
	assert(hit!=null and hit.distance_to(center)<.02)
	var arrays: Array=sculpt.lawn.mesh.surface_get_arrays(0)
	assert(arrays[Mesh.ARRAY_NORMAL][0].y>.99,"Terrain normals point up")
	assert(not placement._terrain_allowed(preload("res://features/market/catalog.gd").by_id("bench"),Vector2(0,87),"garden"),"Rigid objects reject sloping foundations")
	var raised: PackedFloat32Array=sculpt.heights.duplicate()
	sculpt.undo()
	assert(sculpt.heights==initial)
	sculpt.redo()
	assert(sculpt.heights==raised)
	assert(session.store.apply_shape({"type":"brush","points":[center],"width":2.0},session.store.catalog.default_style("brick"),"paint")>0)
	sculpt.undo()
	assert(sculpt.heights==raised and not sculpt.last_error.is_empty(),"Undo cannot undermine a new path")
	session.store.apply_shape({"type":"brush","points":[center],"width":3.0},{},"erase")
	sculpt.undo()
	assert(sculpt.heights==initial)
	sculpt.redo()
	assert(sculpt.heights==raised)
	assert(sculpt.begin_stroke())
	sculpt.dab(center,6,2,.1,"lower",.1)
	sculpt.cancel_stroke()
	assert(sculpt.heights==raised)
	var saved: Dictionary=session.store.snapshot()
	# Real physics must hit the raised mesh, then the basin below the former floor.
	await physics_frame
	await physics_frame
	var space=world.get_world_3d().direct_space_state
	var ray=PhysicsRayQueryParameters3D.create(Vector3(0,15,90),Vector3(0,-5,90),1)
	var ground_hit=space.intersect_ray(ray)
	assert(not ground_hit.is_empty())
	assert(absf(ground_hit.position.y-sculpt.sample_height(center))<.02)
	stroke(center,"lower",90)
	assert(sculpt.sample_height(center)<-.5)
	assert(sculpt.validate(sculpt.snapshot()))
	await physics_frame
	await physics_frame
	ground_hit=space.intersect_ray(ray)
	assert(absf(ground_hit.position.y-sculpt.sample_height(center))<.02,"No phantom underfloor in a lowered basin")
	# Actual capsule settles on the lowered floor; movement remains ordinary physics.
	world.player.position=Vector3(0,1,90)
	world.player.movement_enabled=false
	for i in range(55): await physics_frame
	assert(absf(world.player.position.y-sculpt.sample_height(center))<.15)
	world.player.position=Vector3(0,.2,18)
	stroke(center,"level",20,6,2,.5)
	assert(sculpt.validate(sculpt.snapshot()))
	stroke(center,"smooth",20)
	assert(sculpt.validate(sculpt.snapshot()))
	# Owner boundary and saved seed/geometry checks are fail-closed and atomic.
	var preserved: PackedFloat32Array=sculpt.heights.duplicate()
	session.store.actor_id="visitor"
	assert(not sculpt.begin_stroke())
	sculpt.undo()
	assert(sculpt.heights==preserved)
	session.store.actor_id="local-demo"
	var bad: Dictionary=saved.duplicate(true)
	bad.terrain.heights[0]=1
	assert(not session.store.restore_snapshot(bad))
	assert(sculpt.heights==preserved)
	bad=saved.duplicate(true); bad.terrain.geometry="foreign"
	assert(not session.store.restore_snapshot(bad))
	bad=saved.duplicate(true); bad.terrain.heights[100]=NAN
	assert(not session.store.restore_snapshot(bad))
	assert(sculpt.heights==preserved)
	# Occupied content and painted paths cannot be undermined.
	assert(placement.begin("bench","garden"))
	assert(placement.place_at(Vector2(0,65)))
	placement.finish()
	var plant_before: Dictionary=placement.store.data.duplicate(true)
	stroke(Vector2(0,65),"lower",15,4)
	assert(absf(sculpt.sample_height(Vector2(0,65))-.1)<.00001)
	assert(placement.store.data==plant_before)
	assert(session.store.apply_shape({"type":"brush","points":[Vector2(5,65)],"width":3.0},session.store.catalog.default_style("brick"),"paint")>0)
	stroke(Vector2(5,65),"raise",15,4)
	assert(absf(sculpt.sample_height(Vector2(5,65))-.1)<.00001)
	stroke(Vector2(0,32),"raise",10,4)
	assert(absf(sculpt.sample_height(Vector2(0,32.5))-.1)<.00001)
	assert(world.get_node("Garden_02/WedgeGround").mesh==original_neighbor)
	assert(is_nan(sculpt.sample_height(Vector2(100,50))))
	# Load a valid elevation with unchanged original paths and inventory.
	var path: String=session.store.default_save_path()
	assert(session.store.save_to())
	var expected: PackedFloat32Array=sculpt.heights.duplicate()
	world.free()
	world=load("res://main.tscn").instantiate()
	root.add_child(world)
	await process_frame
	session=world.ground_editor_session
	sculpt=session.sculpt
	assert(session.save_loaded_ok)
	assert(sculpt.heights==expected)
	assert(session.store.cells.size()>0)
	assert(world.market_garden.roots.garden.get_child_count()==1)
	# Old flat snapshots load as the unchanged baseline and remain usable.
	assert(session.store.restore_snapshot(flat))
	assert(sculpt.heights==initial)
	# UI entry and mode transitions work; release over GUI commits a single stroke.
	session.open()
	session._set_sculpt_mode(true)
	assert(session.sculpt_ui.visible and not session.panel.visible)
	assert(sculpt.begin_stroke())
	sculpt.dab(center,5,1,.1,"raise",.1)
	session.painting=true
	var release:=InputEventMouseButton.new()
	release.button_index=MOUSE_BUTTON_LEFT; release.pressed=false; release.position=Vector2(25,25)
	session._input(release)
	assert(not sculpt.transaction and not session.painting)
	session.close()
	assert(not session.active and not session.sculpt_mode)
	# Focus-loss/autosave commits a pending sculpt stroke before its checkpoint.
	assert(sculpt.begin_stroke())
	sculpt.dab(Vector2(0,95),4,1,.1,"raise",.1)
	assert(not session.store.save_to(),"Pending strokes cannot be serialized half-way")
	# Vault includes additive terrain data, no separate unsaved side store.
	assert(world.local_vault.save(),world.local_vault.last_error)
	assert(not sculpt.transaction)
	var zip:=ZIPReader.new()
	assert(zip.open(Profiles.save_root()+"vault/latest.zip")==OK)
	var record: Dictionary=JSON.parse_string(zip.read_file("ground_cover/local_demo_neighborhood_garden_01.json").get_string_from_utf8())
	assert(record.terrain.heights.size()==sculpt.heights.size())
	zip.close()
	var expected_file:=FileAccess.open("user://terrain_fixture_expected.json",FileAccess.WRITE)
	expected_file.store_string(JSON.stringify(sculpt.snapshot()))
	expected_file.close()
	print("PASS terrain sculpt: raise/lower/level/smooth, atomic validation, grade limits, shared picking/placement, physical basin floor, owner/edge/content/path guards, undo/redo/cancel, restore, old saves, UI, vault. 40 numerical dabs + mesh/collision flush: ",elapsed," us; not rendered hardware certification.")
	world.free()
	quit()

func restart_read() -> void:
	var expected: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("user://terrain_fixture_expected.json"))
	var restored=load("res://main.tscn").instantiate()
	root.add_child(restored)
	await process_frame
	assert(restored.ground_editor_session!=null)
	var editor=restored.ground_editor_session
	assert(editor.save_loaded_ok)
	assert(editor.sculpt.heights==PackedFloat32Array(expected.heights))
	assert(editor.sculpt.validate(expected))
	await physics_frame
	await physics_frame
	var center:=Vector2(0,90)
	var ray=PhysicsRayQueryParameters3D.create(Vector3(0,15,90),Vector3(0,-5,90),1)
	var hit=restored.get_world_3d().direct_space_state.intersect_ray(ray)
	assert(not hit.is_empty() and absf(hit.position.y-editor.sculpt.sample_height(center))<.02)
	print("PASS terrain separate-process restart: exact saved elevations, mesh and physics restore")
	restored.free()
	quit()
