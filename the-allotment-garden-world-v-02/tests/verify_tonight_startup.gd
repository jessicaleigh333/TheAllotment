extends SceneTree
const Profiles := preload("res://features/profiles/local_profiles.gd")
func _initialize() -> void: call_deferred("verify")
func verify() -> void:
	assert(ProjectSettings.get_setting("application/config/use_custom_user_dir"))
	assert(OS.get_user_data_dir().ends_with("TheAllotment-Tonight-Test"))
	assert(Profiles.new().read().profiles.is_empty())
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await process_frame
	await process_frame
	await process_frame
	assert(current_scene.scene_file_path == "res://features/title/title_screen.tscn")
	var index := Profiles.new().read()
	assert(index.profiles.size() == 1 and index.profiles[0].name == "Tonight Test")
	var id: String = index.active
	change_scene_to_file("res://features/development/tonight.tscn")
	await process_frame
	await process_frame
	await process_frame
	assert(Profiles.new().read().active == id and Profiles.new().read().profiles.size() == 1)
	print("PASS: isolated test directory, F5 title entry, persistent test profile, idempotent reopen")
	quit()
