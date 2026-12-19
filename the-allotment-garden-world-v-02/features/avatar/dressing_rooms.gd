extends RefCounted
## Stable stage IDs and profile-local presentation settings, separate from appearance.
const Profiles := preload("res://features/profiles/local_profiles.gd")
const SCENES := [
	{"id":"french_cottage", "title":"French cottage", "image":"res://assets/dressing_rooms/french_cottage.png", "ground_anchor":Vector2(.5,.86), "key_color":Color("fff2e4"), "key_energy":.64, "fill_energy":.30},
	{"id":"waterfall_terrace", "title":"Waterfall terrace", "image":"res://assets/dressing_rooms/waterfall_terrace.jpg", "ground_anchor":Vector2(.5,.86), "key_color":Color("fff8ef"), "key_energy":.62, "fill_energy":.32}
]

static func find_scene(id: String) -> Dictionary:
	for scene in SCENES:
		if scene.id == id: return scene
	return SCENES[0]

static func load_selected(path: String = "") -> String:
	if path.is_empty(): path = Profiles.save_root()+"avatar/dressing_room.cfg"
	var config := ConfigFile.new()
	if config.load(path) != OK: return SCENES[0].id
	return find_scene(str(config.get_value("stage","id",""))).id

static func save_selected(id: String, path: String = "") -> bool:
	if find_scene(id).id != id: return false
	if path.is_empty(): path = Profiles.save_root()+"avatar/dressing_room.cfg"
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir())) != OK: return false
	var config := ConfigFile.new()
	config.set_value("stage","id",id)
	if config.save(path+".tmp") != OK: return false
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(path+".tmp"),ProjectSettings.globalize_path(path)) == OK
