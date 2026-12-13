extends RefCounted
## Official, Git-tracked authoring layer over catalog.v1.json. No player saves here.
const Designs := preload("res://features/market/designs.gd")
const Stack := preload("res://features/market/stack_rules.gd")
const PATH := "res://data/items/catalog.authored.v1.json"
var items := {}
var error := ""
var document := {}
var original_bytes := PackedByteArray()

func read(sources: Dictionary) -> bool:
	items = {}
	var file := FileAccess.open(PATH,FileAccess.READ)
	if file == null or file.get_length()>2000000:
		error = "Official catalog is missing, unreadable or oversized. Existing files were kept."
		return false
	var parser := JSON.new()
	original_bytes = file.get_buffer(file.get_length())
	if parser.parse(original_bytes.get_string_from_utf8())!=OK or not parser.data is Dictionary or parser.data.get("schema_version")!=1 or not parser.data.get("items") is Dictionary:
		error = "Official catalog is malformed. Existing files were kept."
		return false
	var records: Dictionary = parser.data.items
	if not valid(records,sources):
		error = "Official catalog contains an invalid template, recipe or ingredient cycle. Existing files were kept."
		return false
	items = records.duplicate(true)
	document = parser.data
	error = ""
	return true

static func valid(records: Dictionary, sources: Dictionary) -> bool:
	var known := sources.duplicate()
	for id in records:
		if not id is String: return false
		known[id] = true
	for id in records:
		if not Designs.valid(id,records[id],known) or not sources.has(records[id].template): return false
	var finished := {}
	for id in records:
		if not acyclic(id,records,{},finished): return false
	return true

static func acyclic(id: String, records: Dictionary, visiting: Dictionary, finished: Dictionary) -> bool:
	if finished.has(id) or not records.has(id): return true
	if visiting.has(id): return false
	visiting[id] = true
	for ingredient in records[id].ingredients:
		if not acyclic(ingredient,records,visiting,finished): return false
	visiting.erase(id)
	finished[id] = true
	return true

static func revision(recipe: Dictionary) -> String:
	return JSON.stringify(recipe).sha256_text() if not recipe.is_empty() else ""

static func availability() -> String:
	if not OS.has_feature("editor") or FileAccess.file_exists("res://project.binary"):
		return "Official saving is unavailable in exported builds. Open the Godot development checkout to save catalog changes."
	var root := ProjectSettings.globalize_path("res://").trim_suffix("/").get_base_dir().path_join(".git")
	if not FileAccess.file_exists(root) and not DirAccess.dir_exists_absolute(root):
		return "Official saving requires the version-controlled Godot development checkout."
	return ""

func save(recipe: Dictionary, id: String, expected_revision: String, sources: Dictionary) -> String:
	error = availability()
	if not error.is_empty(): return ""
	# Directory creation is an exclusive cross-process lock. Never break another writer's lock.
	var lock := ProjectSettings.globalize_path(PATH)+".lock"
	if DirAccess.make_dir_absolute(lock)!=OK:
		error = "Official catalog is busy or not writable. Retry after the other editor finishes."
		return ""
	var result := save_locked(recipe,id,expected_revision,sources)
	DirAccess.remove_absolute(lock)
	return result

func save_locked(recipe: Dictionary, id: String, expected_revision: String, sources: Dictionary) -> String:
	if not read(sources): return ""
	if id.is_empty():
		id = "design_"+Crypto.new().generate_random_bytes(12).hex_encode()
		while items.has(id) or sources.has(id): id = "design_"+Crypto.new().generate_random_bytes(12).hex_encode()
	elif revision(items.get(id,{}))!=expected_revision:
		error = "This item changed after you opened it. Reopen Edit Item before saving; your draft has been kept."
		return ""
	if items.has(id) and items[id].template!=recipe.get("template"):
		error = "The source template cannot be changed when editing an existing item."
		return ""
	var next := items.duplicate(true)
	next[id] = recipe.duplicate(true)
	if not valid(next,sources):
		error = "Check name, category, dimensions, template and ingredients. Recipes must not contain cycles."
		return ""
	if not Stack.can_resize(recipe.template) and not Designs.dimensions(recipe).is_equal_approx(Stack.original_size(recipe.template)):
		error = "Living plants use species dimensions and wearables fit the avatar. Reopen the item to use its supported dimensions. Your draft has been kept."
		return ""
	document.items = next
	var serialized := JSON.stringify(document,"  ")+"\n"
	if serialized.to_utf8_buffer().size()>2000000:
		error = "Official catalog exceeds the authoring size limit. Nothing was changed."
		return ""
	var temporary := PATH+".tmp"
	var file := FileAccess.open(temporary,FileAccess.WRITE)
	if file == null:
		error = "Official catalog is not writable. Nothing was saved."
		return ""
	file.store_string(serialized)
	file.flush()
	var write_error := file.get_error()
	file.close()
	# Also detect edits from tools that do not participate in our lock.
	if write_error!=OK or FileAccess.get_file_as_bytes(PATH)!=original_bytes or DirAccess.rename_absolute(ProjectSettings.globalize_path(temporary),ProjectSettings.globalize_path(PATH))!=OK:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temporary))
		error = "Official catalog changed or could not be replaced. Reopen the item and retry. Previous data was kept."
		return ""
	items = next
	error = ""
	return id
