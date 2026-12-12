extends Node
## This branch uses a dedicated Godot user-data directory; never adopts normal saves.
const Profiles := preload("res://features/profiles/local_profiles.gd")

func _ready() -> void:
	var profiles := Profiles.new()
	var index := profiles.read()
	if not index.is_empty() and index.profiles.is_empty():
		profiles.create("Tonight Test")
	get_tree().call_deferred("change_scene_to_file", "res://features/title/title_screen.tscn")
