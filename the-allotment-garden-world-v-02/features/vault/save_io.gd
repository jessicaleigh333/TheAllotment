extends RefCounted
## Explicit encrypted runtime session, inactive unless a caller unlocks it.
## Secret material crosses inherited pipes only; no CLI/env/socket unlock route.
static var active := false
static var _failed := false
static var _encrypted_intent := false
static var last_error := ""
static var recovered := false
static var _stdio: FileAccess
static var _stderr: FileAccess
static var _pid := -1
static var _files: Dictionary = {}
static var _revision := 0
static var _pending: Dictionary = {}
static var _batch := false

static func unlock(root: String, garden_id: String, password: String, recovery: String, create: bool, python: String, helper: String, recovering: bool = false, new_recovery: String = "") -> bool:
	# Once opted in, this process never falls back to plaintext, even on invalid
	# parameters, helper death or explicit locking. Restart to use legacy mode.
	_encrypted_intent = true
	if active or _stdio != null: return false
	# The caller explicitly selects trusted executables, helper and a NEW root.
	# No implicit legacy discovery or automatic adoption of any user:// files.
	if not root.is_absolute_path() or not helper.is_absolute_path() or not python.is_absolute_path(): return false
	var process := OS.execute_with_pipe(python, PackedStringArray([helper]), true)
	if process.is_empty():
		_failed = true
		last_error = "Encrypted save helper could not start."
		return false
	_stdio = process.stdio
	_stderr = process.stderr
	_pid = process.pid
	var result := _request({"action":"recover" if recovering else "open", "root":root,"garden":garden_id,"password":password,"recovery":recovery,"new_recovery":new_recovery,"create":create})
	if not result.get("ok",false):
		last_error = "Encrypted workspace could not be unlocked. Existing saves were kept."
		lock()
		_failed = true
		return false
	_accept(result)
	_failed = false
	active = true
	return true

static func lock() -> void:
	if _stdio != null:
		_stdio.store_line('{"action":"close"}')
		_stdio.flush()
		_stdio.close()
	_stdio = null
	_stderr = null
	_pid = -1
	_files.clear()
	_pending.clear()
	_batch = false
	active = false
	_failed = false
	recovered = false

static func _request(value: Dictionary) -> Dictionary:
	if _stdio == null: return {}
	_stdio.store_line(JSON.stringify(value))
	_stdio.flush()
	var parser := JSON.new()
	if parser.parse(_stdio.get_line()) != OK or not parser.data is Dictionary: return {}
	return parser.data

static func _accept(result: Dictionary) -> void:
	_files = result.get("files",{})
	_revision = int(result.get("revision",0))
	recovered = bool(result.get("recovered",false))
	last_error = "Previous good generation loaded; explicitly recover before saving." if recovered else ""

static func handles(path: String) -> bool:
	# Fail closed for ALL user:// paths while active, including unsupported names.
	return _encrypted_intent and path.begins_with("user://")

static func exists(path: String) -> bool:
	if not handles(path): return FileAccess.file_exists(path)
	var key := path.trim_prefix("user://")
	return _pending.has(key) or _files.has(key)

static func read_text(path: String, max_bytes: int = 32000000) -> String:
	if max_bytes < 0: return ""
	if not handles(path):
		var file := FileAccess.open(path,FileAccess.READ)
		if file == null: return ""
		var length := file.get_length()
		if length > max_bytes: return ""
		# Read at most the checked length plus one. A concurrently appended or
		# truncated legacy file is rejected without reading unbounded contents.
		var bytes := file.get_buffer(length+1)
		if bytes.size() != length: return ""
		return bytes.get_string_from_utf8()
	var key := path.trim_prefix("user://")
	var text := str(_pending.get(key,_files.get(key,"")))
	return text if text.to_utf8_buffer().size() <= max_bytes else ""

static func directory_exists(path: String) -> bool:
	if not handles(path): return DirAccess.dir_exists_absolute(path)
	var prefix := path.trim_prefix("user://").trim_suffix("/")+"/"
	for key in _files:
		if str(key).begins_with(prefix): return true
	return false

static func write_json(path: String, value: Dictionary) -> bool:
	if not handles(path): return false
	if not active: return false
	if _failed: return false
	if recovered: return false
	var update := {path.trim_prefix("user://"):JSON.stringify(value)}
	if _batch:
		_pending.merge(update,true)
		return true
	return _commit(update)

static func _commit(updates: Dictionary) -> bool:
	var result := _request({"action":"write","revision":_revision,"updates":updates})
	if not result.get("ok",false):
		_failed = true
		last_error = "Encrypted save was not confirmed. Reopen before retrying."
		return false
	_accept(result)
	return true

static func begin_checkpoint() -> bool:
	if not active or _batch or recovered or _failed: return false
	_pending.clear()
	_batch = true
	return true

static func end_checkpoint(success: bool) -> bool:
	if not _batch: return false
	var result := success and (_pending.is_empty() or _commit(_pending))
	_pending.clear()
	_batch = false
	return result

static func restore_previous() -> bool:
	if not active or _batch or _failed: return false
	var result := _request({"action":"restore_previous"})
	if not result.get("ok",false): return false
	_accept(result)
	return true
