extends SceneTree
var out := ""
var entries := {}
var captures: Array[Dictionary] = []
func _initialize() -> void: call_deferred("run")
func take(id: String) -> void:
	if not entries.has(id): return
	for frame in 3: await process_frame
	await RenderingServer.frame_post_draw
	var picture := root.get_texture().get_image()
	assert(picture.save_png(out.path_join(id+".png"))==OK)
	captures.append({"id":id,"title":entries[id].title,"access":entries[id].access,"file":id+".png","captured_at":Time.get_datetime_string_from_system(true)+"Z","notes":"Existing standalone launcher rendered at native Full HD; automatic network checking disabled before startup."})
	print("CAPTURE ",id)
func run() -> void:
	assert(OS.get_environment("ALLOTMENT_VISUAL_ISOLATED")=="1" and DisplayServer.get_name()!="headless")
	root.unresizable = false
	root.size = Vector2i(1920,1080)
	root.content_scale_size = Vector2i(1920,1080)
	out = OS.get_cmdline_user_args()[0]
	for entry in JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[1])).entries: entries[entry.id] = entry
	var app = load("res://launcher.tscn").instantiate()
	app.auto_check = false
	root.add_child(app)
	await take("AL-07-100")
	app.automatic.button_pressed = false
	await take("AL-07-101")
	app._offline()
	await take("AL-07-102")
	var media := "user://invalid-audit-media"
	DirAccess.make_dir_recursive_absolute(media)
	var manifest := FileAccess.open(media+"/starter-update.json",FileAccess.WRITE)
	manifest.store_string("{}");manifest.close()
	var archive := FileAccess.open(media+"/starter-game.zip",FileAccess.WRITE)
	archive.store_string("invalid fixture archive");archive.close()
	await app._install_media_if_newer(ProjectSettings.globalize_path(media))
	await take("AL-07-103")
	var report := {"captures":captures,"unavailable":[],"checks":["Standalone launcher rendered without network checks or installing a game; actual invalid-media verification message captured."],"engine":Engine.get_version_info().string,"display":DisplayServer.get_name(),"adapter":RenderingServer.get_video_adapter_name(),"renderer":RenderingServer.get_current_rendering_method()}
	var file := FileAccess.open(out.path_join("runtime.json"),FileAccess.WRITE)
	file.store_string(JSON.stringify(report,"\t"));file.close()
	print("PASS actual visual inventory: ",captures.size())
	quit()
