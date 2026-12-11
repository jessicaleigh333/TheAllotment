extends RefCounted
## Device-local land grants. This file can never authorize verified currency or trades.
const Profiles := preload("res://features/profiles/local_profiles.gd")
const VERSION := 1
const WORLD_SEED := 20261013
const PARCEL_PRICE := 100
const MAX_TEST_RUNES := 10000000
const LEGACY_CONTEXT := "local_demo_neighborhood_garden_01"
const LEGACY_ACTOR := "local-demo"
var uses_profile_root := true
var root_path: String
var path: String
var data: Dictionary = {}
var readable := true
var last_error := ""

func _init(save_root_override: String = "") -> void:
	uses_profile_root = save_root_override.is_empty()
	root_path = Profiles.save_root() if uses_profile_root else save_root_override
	if not root_path.ends_with("/"): root_path += "/"
	path = root_path + "estate.json"
	if FileAccess.file_exists(path):
		data = _read(path)
		if not valid(data):
			readable = false
			last_error = "Your estate save is damaged or uses a newer format. Its files were kept unchanged."
		return
	data = _new_estate()
	var legacy := _legacy_files()
	if not _validate_legacy(legacy):
		readable = false
		return
	if not legacy.is_empty():
		if not _backup_legacy(legacy):
			readable = false
			return
		data.migration = {"source": "local-neighborhood-v1", "world_seed": WORLD_SEED, "context_id": LEGACY_CONTEXT, "owner_id": LEGACY_ACTOR, "recovery_folder": "estate-migration-original", "files": legacy}
		# Existing preview progress was authorized in Garden 01. Keep that exact scope.
		if legacy.has("market.json") or legacy.has("session.json") or legacy.any(func(file: String) -> bool: return file.begins_with("ground_cover/")):
			data.selected_starting_id = "Garden_01"
			data.parcels.Garden_01.owned = true
			data.parcels.Garden_01.grant = "legacy-local"
	if not _commit(data): readable = false

func _new_estate() -> Dictionary:
	var parcels := {}
	for index in range(1, 10):
		var id := "Garden_%02d" % index
		parcels[id] = {"geometry_id": "founding-nine-v1/" + id, "owned": false, "grant": ""}
	var identity := Crypto.new().generate_random_bytes(16).hex_encode()
	return {"version": VERSION, "authority": "device-local-test", "estate_id": identity, "player_id": Crypto.new().generate_random_bytes(16).hex_encode(), "world_seed": WORLD_SEED, "layout_id": "founding-nine-v1", "selected_starting_id": "", "parcels": parcels, "local_test_runes": 0, "boundaries": {}}

static func context_for_parcel(parcel: String) -> String:
	return "local_demo_neighborhood_garden_" + parcel.trim_prefix("Garden_").to_lower()

func owns(parcel: String) -> bool:
	return readable and _profile_current() and data.get("parcels", {}).has(parcel) and bool(data.parcels[parcel].owned)

func owned_parcels() -> Array[String]:
	var result: Array[String] = []
	if readable:
		for parcel in data.parcels:
			if owns(parcel): result.append(parcel)
	result.sort()
	return result

func select_starting(parcel: String) -> bool:
	if not readable: return false
	if not data.selected_starting_id.is_empty(): return _fail("Your free starting garden has already been selected.")
	if not data.parcels.has(parcel): return _fail("Choose one of the nine available garden wedges.")
	var next := data.duplicate(true)
	next.selected_starting_id = parcel
	next.parcels[parcel].owned = true
	next.parcels[parcel].grant = "free-local"
	return _commit(next)

func grant_test_runes(amount: int = 500) -> bool:
	if not readable: return false
	if amount <= 0 or int(data.local_test_runes) + amount > MAX_TEST_RUNES: return _fail("Choose a valid local test Rune amount.")
	var next := data.duplicate(true)
	next.local_test_runes = int(next.local_test_runes) + amount
	return _commit(next)

func acquire(parcel: String) -> bool:
	if not readable: return false
	if data.selected_starting_id.is_empty(): return _fail("Select your free starting wedge first.")
	if not data.parcels.has(parcel) or owns(parcel): return _fail("Choose an available garden wedge.")
	if int(data.local_test_runes) < PARCEL_PRICE: return _fail("You need 100 Local test Runes for this wedge.")
	var next := data.duplicate(true)
	next.local_test_runes = int(next.local_test_runes) - PARCEL_PRICE
	next.parcels[parcel].owned = true
	next.parcels[parcel].grant = "local-test-runes"
	return _commit(next)

static func adjacent(a: String, b: String) -> bool:
	var ids: Array[String] = []
	for index in range(1, 10): ids.append("Garden_%02d" % index)
	if not ids.has(a) or not ids.has(b): return false
	var gap := absi(ids.find(a) - ids.find(b))
	return gap == 1 or gap == 8

static func boundary_key(a: String, b: String) -> String:
	return a + "|" + b if a < b else b + "|" + a

func boundary_removed(a: String, b: String) -> bool:
	return owns(a) and owns(b) and adjacent(a, b) and bool(data.boundaries.get(boundary_key(a, b), false))

func set_boundary(a: String, b: String, removed: bool) -> bool:
	if not owns(a) or not owns(b) or not adjacent(a, b): return _fail("Both adjoining wedges must belong to you before changing their shared boundary.")
	var next := data.duplicate(true)
	if removed: next.boundaries[boundary_key(a, b)] = true
	else: next.boundaries.erase(boundary_key(a, b))
	return _commit(next)

func save() -> bool:
	return _commit(data)

func valid(value: Variant) -> bool:
	if not value is Dictionary or value.get("version") != VERSION or value.get("authority") != "device-local-test": return false
	if not value.get("estate_id") is String or value.estate_id.length() != 32 or not value.estate_id.is_valid_hex_number(false): return false
	if not value.get("player_id") is String or value.player_id.length() != 32 or not value.player_id.is_valid_hex_number(false): return false
	if value.get("world_seed") != WORLD_SEED or value.get("layout_id") != "founding-nine-v1": return false
	if not value.get("selected_starting_id") is String or not value.get("parcels") is Dictionary: return false
	if value.parcels.size() < 9 or value.parcels.size() > 256 or not value.get("boundaries") is Dictionary: return false
	if not _whole(value.get("local_test_runes"), 0, MAX_TEST_RUNES): return false
	for index in range(1, 10):
		var id := "Garden_%02d" % index
		if not value.parcels.has(id) or not value.parcels[id] is Dictionary or value.parcels[id].get("geometry_id") != "founding-nine-v1/" + id: return false
	var count := 0
	for id in value.parcels:
		var parcel = value.parcels[id]
		if not id is String or id.is_empty() or id.length() > 80 or not parcel is Dictionary: return false
		if not parcel.get("geometry_id") is String or not parcel.get("owned") is bool or not parcel.get("grant") is String: return false
		if parcel.owned:
			count += 1
			if parcel.grant not in ["free-local", "legacy-local", "local-test-runes"]: return false
		elif not parcel.grant.is_empty(): return false
	if value.selected_starting_id.is_empty():
		if count > 0: return false
	elif not value.parcels.has(value.selected_starting_id) or not value.parcels[value.selected_starting_id].owned: return false
	for key in value.boundaries:
		if not key is String or value.boundaries[key] != true: return false
		var pair: PackedStringArray = key.split("|")
		if pair.size() != 2 or not adjacent(pair[0], pair[1]) or key != boundary_key(pair[0], pair[1]): return false
		if not value.parcels[pair[0]].owned or not value.parcels[pair[1]].owned: return false
	return true

static func _whole(value: Variant, low: int, high: int) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value) == floorf(float(value)) and value >= low and value <= high

func _read(file_path: String, max_bytes: int = 2000000) -> Dictionary:
	var file := FileAccess.open(file_path, FileAccess.READ)
	if file == null or file.get_length() > max_bytes: return {}
	var parser := JSON.new()
	if parser.parse(file.get_as_text()) != OK or not parser.data is Dictionary: return {}
	return parser.data

func _legacy_files() -> Array[String]:
	var files: Array[String] = []
	for name in ["market.json", "session.json", "avatar/appearance.json", "vault/latest.zip", "vault/previous.zip"]:
		if FileAccess.file_exists(root_path + name): files.append(name)
	if DirAccess.dir_exists_absolute(root_path + "ground_cover"):
		for name in DirAccess.get_files_at(root_path + "ground_cover"):
			if name.ends_with(".json"): files.append("ground_cover/" + name)
	files.sort()
	return files

func _validate_legacy(files: Array[String]) -> bool:
	for name in files:
		if not name.ends_with(".json"): continue
		var value := _read(root_path + name, 32000000 if name.begins_with("ground_cover/") else 2000000)
		if value.is_empty(): return _fail("Existing progress could not be read. Estate migration stopped; your files were kept unchanged.")
		if name == "market.json":
			if value.get("version") != 1 or not value.get("placed") is Array or not value.get("owned") is Dictionary or not value.get("favorites") is Array or not _whole(value.get("runes"), 0, 10000000): return _fail("Your market save format needs recovery or a newer game. Estate migration did not change it.")
		elif name == "session.json":
			if value.get("version") != 1 or not value.get("position") is Array or value.position.size() != 3: return _fail("Your session format needs recovery or a newer game. Estate migration did not change it.")
		elif name == "ground_cover/favorites.json":
			if value.get("schema_version") != 1 or not value.get("colors") is Array or not value.get("combinations") is Array: return _fail("Your landscaping favorites need recovery or a newer game. Estate migration did not change them.")
		elif name.begins_with("ground_cover/"):
			if value.get("schema_version") != 1 or not value.get("cells") is Array or not value.get("styles") is Array or value.get("world_seed") != WORLD_SEED: return _fail("Your landscaping format needs recovery or a newer game. Estate migration did not change it.")
		elif name == "avatar/appearance.json":
			if value.get("schema_version") != 1 or not value.get("appearance") is Dictionary: return _fail("Your appearance format needs recovery or a newer game. Estate migration did not change it.")
	return true

func _backup_legacy(files: Array[String]) -> bool:
	var recovery := root_path + "estate-migration-original/"
	var manifest := {"version": 1, "files": {}}
	for name in files:
		var source := FileAccess.get_file_as_bytes(root_path + name)
		var target := recovery + name
		if source.is_empty(): return _fail("Migration backup could not read existing progress. No estate was created.")
		if FileAccess.file_exists(target):
			if FileAccess.get_file_as_bytes(target) != source: return _fail("A migration recovery copy differs from current progress. Both copies were kept for recovery.")
		else:
			if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(target.get_base_dir())) != OK: return _fail("Migration backup folder could not be created. Existing saves were kept.")
			if DirAccess.copy_absolute(ProjectSettings.globalize_path(root_path + name), ProjectSettings.globalize_path(target)) != OK: return _fail("Migration backup could not be written. Existing saves were kept.")
			if FileAccess.get_file_as_bytes(target) != source: return _fail("Migration backup verification failed. Existing saves were kept.")
		manifest.files[name] = _digest(source)
	return _atomic_json(recovery + "manifest.json", manifest) or _fail("Migration backup manifest could not be written. Existing saves were kept.")

func _commit(next: Dictionary) -> bool:
	if not readable: return false
	if not _profile_current(): return _fail("The active profile changed. Reload your estate before changing land or Local test Runes.")
	if not valid(next): return _fail("The estate change is invalid. Your previous save was kept.")
	if FileAccess.file_exists(path):
		# Refuse writes if another reader changed the save or it became damaged.
		var current := _read(path)
		if not valid(current) or not _same(current, data): return _fail("The estate save changed or became unreadable. Reload before changing land.")
		if DirAccess.copy_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path(root_path + "estate.previous.json")) != OK: return _fail("The previous estate checkpoint could not be kept. No land or Runes changed.")
	if not _atomic_json(path, next): return _fail("The estate could not be saved. No land or Local test Runes changed.")
	data = next.duplicate(true)
	last_error = ""
	return true

func recover_previous() -> bool:
	if not _profile_current(): return _fail("The active profile changed. Reload your estate before recovering its checkpoint.")
	var previous := _read(root_path + "estate.previous.json")
	if not valid(previous): return _fail("No valid previous estate checkpoint is available. Existing files were kept.")
	if FileAccess.file_exists(path):
		var bytes := FileAccess.get_file_as_bytes(path)
		var rejected := path + ".rejected-" + _digest(bytes).substr(0, 16)
		if not FileAccess.file_exists(rejected) and DirAccess.copy_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path(rejected)) != OK: return _fail("The rejected estate could not be preserved. Recovery stopped.")
	if not _atomic_json(path, previous): return _fail("The previous estate could not be restored. Existing files were kept.")
	data = previous
	readable = true
	last_error = ""
	return true

func _atomic_json(file_path: String, value: Dictionary) -> bool:
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(file_path.get_base_dir())) != OK: return false
	var file := FileAccess.open(file_path + ".tmp", FileAccess.WRITE)
	if file == null: return false
	file.store_string(JSON.stringify(value))
	file.flush()
	var error := file.get_error()
	file.close()
	if error != OK or not _same(_read(file_path + ".tmp"), value): return false
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(file_path + ".tmp"), ProjectSettings.globalize_path(file_path)) == OK

func _fail(message: String) -> bool:
	last_error = message
	return false

static func _digest(bytes: PackedByteArray) -> String:
	var digest := HashingContext.new()
	digest.start(HashingContext.HASH_SHA256)
	digest.update(bytes)
	return digest.finish().hex_encode()

static func _same(a: Dictionary, b: Dictionary) -> bool:
	# Godot JSON numbers load as floats; normalize both before comparing checkpoints.
	return JSON.stringify(JSON.parse_string(JSON.stringify(a))) == JSON.stringify(JSON.parse_string(JSON.stringify(b)))

func _profile_current() -> bool:
	return not uses_profile_root or Profiles.save_root() == root_path
