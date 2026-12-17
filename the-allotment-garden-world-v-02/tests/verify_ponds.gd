extends SceneTree
const Profiles:=preload("res://features/profiles/local_profiles.gd")
var world
var editor
var sculpt
var ponds
func _initialize() -> void: call_deferred("verify")
func verify() -> void:
	if "--pond-restart-read" in OS.get_cmdline_user_args():
		await restart()
		return
	assert(not Profiles.new().create("Pond fixture").is_empty())
	world=load("res://main.tscn").instantiate()
	root.add_child(world)
	await process_frame
	world.ensure_ground_editor()
	editor=world.ground_editor_session
	sculpt=editor.sculpt
	ponds=sculpt.ponds
	var center:=Vector2(0,92)
	assert(ponds.preview(center,0).is_empty(),"Flat ground cannot hold a pond")
	assert(sculpt.begin_stroke())
	for i in range(70): sculpt.dab(center,8,2,.1,"dig",-1)
	assert(sculpt.commit_stroke())
	assert(sculpt.sample_height(center)<-.8)
	var empty: Dictionary=editor.store.snapshot()
	var proposed: Dictionary=ponds.preview(center,0)
	assert(not proposed.is_empty(),ponds.last_error)
	assert(ponds.records.is_empty(),"Preview does not mutate saved state")
	assert(proposed.region.triangles.size()>10)
	assert(ponds.apply_preview(proposed),ponds.last_error)
	assert(ponds.records.size()==1 and ponds.get_child_count()==1)
	var id: String=ponds.records[0].id
	assert(ponds.at(center)==id)
	assert(ponds.at(Vector2(20,92)).is_empty())
	assert(not world.market_garden.terrains.garden.contains(center),"Submerged ground cannot accept ordinary planting/structures")
	var arrays: Array=ponds.get_child(0).mesh.surface_get_arrays(0)
	for v in arrays[Mesh.ARRAY_VERTEX]:
		assert(absf(v.y-.006)<.00001)
		assert(sculpt.sample_height(Vector2(v.x,v.z))<.0001,"Clipped shoreline follows actual terrain")
	var saved: Dictionary=editor.store.snapshot()
	assert(sculpt.validate(saved.terrain))
	assert(sculpt.begin_stroke())
	var heights: PackedFloat32Array=sculpt.heights.duplicate()
	sculpt.dab(center,4,2,.1,"raise",.1)
	assert(sculpt.heights==heights,"Drain before reshaping a filled pond")
	sculpt.cancel_stroke()
	assert(ponds.preview(center,.2).is_empty(),"Overflow is rejected, not clipped off invisibly")
	assert(ponds.records.size()==1)
	var update: Dictionary=ponds.preview(center,.05)
	assert(not update.is_empty(),ponds.last_error)
	assert(ponds.apply_preview(update))
	assert(ponds.records[0].id==id and ponds.records.size()==1,"Water-level edit retains identity")
	sculpt.undo()
	assert(is_equal_approx(ponds.records[0].level,0))
	assert(ponds.drain(id))
	assert(ponds.records.is_empty() and ponds.get_child_count()==0)
	sculpt.undo()
	assert(ponds.records.size()==1 and ponds.at(center)==id)
	sculpt.redo()
	assert(ponds.records.is_empty())
	# A stale preview is recomputed against actual edited ground at Apply.
	assert(sculpt.begin_stroke())
	for i in range(90): sculpt.dab(center,9,2,.1,"level",.1)
	sculpt.commit_stroke()
	assert(not ponds.apply_preview(proposed),"An old basin preview cannot flood newly leveled land")
	assert(editor.store.restore_snapshot(saved))
	var bad: Dictionary=saved.duplicate(true)
	bad.terrain.ponds[0].level=.2
	assert(not editor.store.restore_snapshot(bad))
	assert(ponds.records[0].level==0)
	bad=saved.duplicate(true); bad.terrain.ponds.append(bad.terrain.ponds[0].duplicate(true))
	assert(not editor.store.restore_snapshot(bad))
	bad=saved.duplicate(true); bad.terrain.ponds[0].seed=[100,100]
	assert(not editor.store.restore_snapshot(bad))
	bad=saved.duplicate(true); bad.terrain.ponds[0].level=NAN
	assert(not editor.store.restore_snapshot(bad))
	assert(ponds.records[0].id==id)
	# Actual UI dispatch previews and confirms Drain; cancellation preserves water.
	editor.open(); editor._set_sculpt_mode(true)
	editor.water_preview={"action":"drain","id":id}
	editor._sculpt_action("cancel")
	assert(ponds.records.size()==1)
	editor.water_preview={"action":"drain","id":id}
	editor._sculpt_action("apply_water")
	assert(ponds.records.is_empty())
	editor._sculpt_action("undo")
	assert(ponds.records.size()==1)
	editor.close()
	assert(world.local_vault.save())
	var expected:=FileAccess.open("user://pond_expected.json",FileAccess.WRITE)
	expected.store_string(JSON.stringify(editor.store.snapshot())); expected.close()
	world.free()
	print("PASS ponds: contained preview/apply/level edit/drain, exact shoreline, submerged placement guard, undo/redo, stale previews, invalid saves, UI cancel, existing vault checkpoint")
	quit()
func restart() -> void:
	var expected: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("user://pond_expected.json"))
	world=load("res://main.tscn").instantiate()
	root.add_child(world)
	await process_frame
	editor=world.ground_editor_session
	assert(editor!=null and editor.save_loaded_ok)
	assert(editor.sculpt.ponds.records==expected.terrain.ponds)
	assert(editor.sculpt.ponds.get_child_count()==1)
	assert(not world.market_garden.terrains.garden.contains(Vector2(0,92)))
	assert(editor.sculpt.validate(expected.terrain))
	var zip:=ZIPReader.new()
	assert(zip.open(Profiles.save_root()+"vault/latest.zip")==OK)
	var stored: Dictionary=JSON.parse_string(zip.read_file("ground_cover/local_demo_neighborhood_garden_01.json").get_string_from_utf8())
	assert(stored.terrain.ponds==expected.terrain.ponds)
	zip.close()
	world.free()
	print("PASS ponds separate-process restore: stable pond ID, geometry, containment, placement and vault")
	quit()
