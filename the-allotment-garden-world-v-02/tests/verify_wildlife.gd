extends SceneTree
const Visitors := preload("res://features/wildlife/visitors.gd")
const Motion := preload("res://features/wildlife/motion.gd")
const Profiles := preload("res://features/profiles/local_profiles.gd")
var world
var wildlife
var demo := false
var shots := ""

func _initialize() -> void: call_deferred("verify")

func photo(title: String) -> void:
	for i in 5: await process_frame
	if not shots.is_empty() and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(shots+title+".png")

func verify() -> void:
	demo = "--watch" in OS.get_cmdline_user_args()
	shots = OS.get_environment("WILDLIFE_SHOTS")
	if OS.get_environment("ALLOTMENT_AVATAR_TEST_ISOLATED")!="1" or not OS.is_debug_build():
		push_error("Wildlife preview needs a separate test profile directory and debug build.")
		quit(1)
		return
	var profiles := Profiles.new()
	if not profiles.read().profiles.is_empty():
		quit(1)
		return
	var profile: String = profiles.create("Wildlife study")
	assert(not profile.is_empty())
	var jan := Time.get_unix_time_from_datetime_string("2026-01-14T00:00:00")
	var jun := Time.get_unix_time_from_datetime_string("2026-06-14T00:00:00")
	var start := jan+Visitors.window(floori(jan/86400.))
	assert(Visitors.schedule(start-1)=="day")
	assert(Visitors.schedule(start)=="roost")
	assert(Visitors.schedule(start+1560)!="roost")
	assert(Visitors.schedule(jun+18*3600+2100)=="day")
	assert(Visitors.schedule(jan)=="night")
	var sim := Motion.new()
	sim.start(10,4)
	for i in 10: sim.points[i] = Vector3(i*.4,0,0)
	sim.index_points()
	assert(sim.nearest(0)==PackedInt32Array([1,2,3,4,5,6,7]))
	sim.step()
	assert(sim.velocities[0].x<sim.last_velocity[0].x)
	world = load("res://main.tscn").instantiate()
	root.add_child(world)
	await process_frame
	await process_frame
	wildlife = world.visitors
	var clock = world.get_node("GardenWeather")
	clock.set_simulation_time(start+20)
	wildlife.update_clock()
	assert(wildlife.flight.displayed==8640)
	assert(not wildlife.pool.visible)
	world.find_child("WatchWildlife",true,false).pressed.emit()
	assert(wildlife.watch.current and not world.player.movement_enabled)
	await photo("Roost")
	world.ensure_ground_editor()
	var sculpt = world.ground_editor_session.sculpt
	var ponds = sculpt.ponds
	var center := Vector2(0,92)
	assert(sculpt.begin_stroke())
	for i in 70: sculpt.dab(center,8,2,.1,"dig",-1)
	assert(sculpt.commit_stroke())
	var proposal: Dictionary = ponds.preview(center,0)
	assert(ponds.apply_preview(proposal))
	wildlife.update_water()
	assert(wildlife.pool.visible)
	if "--film" in OS.get_cmdline_user_args() and not shots.is_empty():
		for frame in 384:
			if frame == 288: wildlife.set_view(true)
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg(shots+"wild%04d.jpg"%frame,.97)
		quit()
		return
	if demo: return
	for i in 100:
		wildlife.flight.motion.step()
		for j in wildlife.flight.motion.points.size():
			var speed: float = wildlife.flight.motion.velocities[j].length()
			assert(speed<=14.001 and speed>=5.999)
			assert(wildlife.flight.motion.points[j].y > -29.)
	await photo("Rolling")
	for i in 210: wildlife.flight.motion.step()
	await photo("Later")
	for cap in [100,500,1000,8640]:
		var count: int = wildlife.flight.motion.points.size()
		wildlife.flight.set_budget(cap)
		assert(wildlife.flight.displayed<=cap and wildlife.flight.motion.points.size()==count)
		var then := Time.get_ticks_usec()
		for frame in 36: await process_frame
		print("birds ",wildlife.flight.displayed," frame ms ",(Time.get_ticks_usec()-then)/36000.)
	wildlife.switch_view.pressed.emit()
	assert(wildlife.waterside)
	await photo("Pond")
	for duck in wildlife.pool.get_children():
		assert(ponds.at(Vector2(duck.global_position.x,duck.global_position.z))==ponds.records[0].id)
	assert(ponds.drain(ponds.records[0].id))
	wildlife.update_water()
	assert(not wildlife.pool.visible and not wildlife.waterside)
	clock.set_simulation_time(jan)
	wildlife.update_clock()
	await photo("Owl")
	assert(wildlife.owl.visible and not wildlife.flight.visible)
	clock.set_simulation_time(jun+12*3600)
	wildlife.update_clock()
	assert(wildlife.flight.displayed==19)
	wildlife.end_watch()
	assert(world.camera.current and world.player.movement_enabled)
	await photo("Garden")
	assert(ponds.apply_preview(ponds.preview(center,0)))
	assert(world.local_vault.save())
	world.free()
	world = load("res://main.tscn").instantiate()
	root.add_child(world)
	await process_frame
	assert(world.visitors.pool.visible and world.visitors.pool.get_child_count()==2)
	assert(world.visitors.night or world.visitors.flight.multimesh != null)
	print("WILDLIFE OK")
	quit()
