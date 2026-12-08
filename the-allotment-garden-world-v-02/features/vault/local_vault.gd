extends Node
## Device-local progress checkpoint plus rotating ZIP backups. No account service.
signal status_changed(message: String)
const SaveIO := preload("res://features/vault/save_io.gd")
const Profiles := preload("res://features/profiles/local_profiles.gd")
const Market := preload("res://features/market/market_store.gd")
var world: Node3D
var save_root := ""
var last_error := ""
var status := "Local vault · autosave every minute"
var timer := 0.0
var busy := false

func configure(target: Node3D) -> void:
 world = target
 save_root = Profiles.save_root()
 # Restore landscaping before play, even if the editor is never opened.
 if SaveIO.directory_exists(save_root+"ground_cover"):
  world.ensure_ground_editor()
 var session := read_session()
 if not session.is_empty():
  world.player.position = Vector3(session.position[0],session.position[1]+.06,session.position[2])
  world.player.rotation.y = float(session.facing)
  world.orbit = float(session.orbit)
  world.pitch = float(session.pitch)
  world.distance = float(session.distance)
  world.focus = world.player.position+Vector3(0,1,0)
  status = "Local vault · restored your garden"
 elif not last_error.is_empty(): status = last_error
 if world.ground_editor_session != null and not world.ground_editor_session.save_loaded_ok:
  status = "Saved landscaping could not be restored. Its file was kept unchanged."
 world.get_tree().auto_accept_quit = false

func read_session() -> Dictionary:
 var path := save_root+"session.json"
 if not SaveIO.exists(path): return {}
 var text := SaveIO.read_text(path,16384)
 if text.is_empty() or text.to_utf8_buffer().size() > 16384:
  last_error = "Vault session could not be read. Existing saves were kept."
  return {}
 var parser := JSON.new()
 if parser.parse(text) != OK or not valid_session(parser.data):
  last_error = "Vault session could not be read. Existing saves were kept."
  return {}
 return parser.data

static func valid_session(value: Variant) -> bool:
 if not value is Dictionary or value.get("version") != 1: return false
 var position = value.get("position")
 if not position is Array or position.size() != 3: return false
 for number in position:
  if not (number is int or number is float) or not is_finite(float(number)) or absf(float(number)) > 400: return false
 if float(position[1]) < -2 or float(position[1]) > 30: return false
 for key in ["facing","orbit","pitch","distance","saved_at"]:
  var number = value.get(key)
  if not (number is int or number is float) or not is_finite(float(number)): return false
 return value.pitch >= .05 and value.pitch <= 1.5 and value.distance >= 2 and value.distance <= 500 and value.saved_at >= 0

func save() -> bool:
 if busy or not is_instance_valid(world): return false
 busy = true
 if SaveIO.active and not SaveIO.begin_checkpoint():
  busy = false
  return fail("Encrypted checkpoint cannot start; explicitly recover or reopen.")
 var ok := _save()
 if SaveIO.active: ok = SaveIO.end_checkpoint(ok) and ok
 busy = false
 status = "Saved to your local vault · "+Time.get_time_string_from_system() if ok else last_error
 status_changed.emit(status)
 return ok

func _save() -> bool:
 last_error = ""
 if Profiles.new().read().is_empty() or Profiles.save_root() != save_root: return fail("The active profile changed. Your files were kept.")
 # Never replace a damaged save with an empty/default garden.
 if SaveIO.exists(save_root+"session.json"):
  read_session()
  if not last_error.is_empty(): return false
 var market := Market.new()
 if not market.readable: return fail(market.last_error)
 if not world.market_garden.save_growth_progress(): return fail("Plant progress could not be saved. Try again.")
 if not SaveIO.exists(market.path) and not market._commit(market.data): return fail(market.last_error)
 if world.ground_editor_session != null:
  if not world.ground_editor_session.save_loaded_ok: return fail("Saved landscaping could not be read. Its file was kept unchanged.")
  var ground = world.ground_editor_session.store
  if ground.transaction: ground.commit_stroke()
  if not ground.save_to(): return fail(ground.last_error)
 var p: Vector3 = world.player.position
 var camera_state: Dictionary = world.market_garden.old_camera if world.market_garden.active else {}
 if not bool(camera_state.get("walking",world.walking_mode)):
  camera_state = {"orbit":world.orbit,"pitch":.28,"distance":4.6}
 var session := {"version":1,"position":[p.x,p.y,p.z],"facing":world.player.rotation.y,"orbit":camera_state.get("orbit",world.orbit),"pitch":camera_state.get("pitch",world.pitch),"distance":camera_state.get("distance",world.distance),"saved_at":Time.get_unix_time_from_system()}
 if not valid_session(session): return fail("The garden position is not ready to save yet.")
 if not atomic_json(save_root+"session.json",session): return fail("Your vault checkpoint could not be written.")
 if not backup(): return fail("Progress was saved, but its backup could not be written. Check free disk space.")
 return true

static func atomic_json(path: String, value: Dictionary) -> bool:
 if SaveIO.handles(path): return SaveIO.write_json(path,value)
 if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir())) != OK: return false
 var file := FileAccess.open(path+".tmp",FileAccess.WRITE)
 if file == null: return false
 file.store_string(JSON.stringify(value))
 file.flush()
 var error := file.get_error()
 file.close()
 return error == OK and DirAccess.rename_absolute(ProjectSettings.globalize_path(path+".tmp"),ProjectSettings.globalize_path(path)) == OK

func backup() -> bool:
 if SaveIO.handles(save_root): return SaveIO.active # Never write plaintext while encrypted mode is locked.
 var folder := save_root+"vault/"
 if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder)) != OK: return false
 var files := _checkpoint_files()
 var zip := ZIPPacker.new()
 if zip.open(folder+"latest.tmp") != OK: return false
 for name in files:
  var bytes := FileAccess.get_file_as_bytes(save_root+name)
  if bytes.is_empty() or zip.start_file(name) != OK or zip.write_file(bytes) != OK or zip.close_file() != OK:
   zip.close()
   return false
 if zip.close() != OK: return false
 var check := ZIPReader.new()
 if check.open(folder+"latest.tmp") != OK: return false
 for name in files:
  if check.read_file(name) != FileAccess.get_file_as_bytes(save_root+name):
   check.close()
   return false
 check.close()
 # Preserve one previous checkpoint; only rotate after verifying the new archive.
 if FileAccess.file_exists(folder+"latest.zip"):
  if DirAccess.rename_absolute(ProjectSettings.globalize_path(folder+"latest.zip"),ProjectSettings.globalize_path(folder+"previous.zip")) != OK: return false
 return DirAccess.rename_absolute(ProjectSettings.globalize_path(folder+"latest.tmp"),ProjectSettings.globalize_path(folder+"latest.zip")) == OK

func fail(message: String) -> bool:
 last_error = message
 return false

func _process(delta: float) -> void:
 timer += delta
 if timer >= 60:
  timer = 0
  save()

func _notification(what: int) -> void:
 if world == null or not is_inside_tree(): return
 if what == NOTIFICATION_APPLICATION_FOCUS_OUT: save()
 elif what == NOTIFICATION_WM_CLOSE_REQUEST:
  if save(): get_tree().quit()
  elif not has_node("QuitAfterSaveFailure"):
   var dialog := ConfirmationDialog.new()
   dialog.name = "QuitAfterSaveFailure"
   dialog.title = "Garden could not be saved"
   dialog.dialog_text = last_error+"\nExisting files were kept. Quit anyway?"
   dialog.confirmed.connect(func() -> void: get_tree().quit())
   dialog.canceled.connect(func() -> void: dialog.queue_free())
   add_child(dialog)
   dialog.popup_centered()

func _checkpoint_files() -> Array[String]:
 var files: Array[String] = []
 for name in ["market.json","session.json","avatar/appearance.json"]:
  if FileAccess.file_exists(save_root+name): files.append(name)
 if SaveIO.directory_exists(save_root+"ground_cover"):
  for name in DirAccess.get_files_at(save_root+"ground_cover"):
   if name.ends_with(".json"): files.append("ground_cover/"+name)
 files.sort()
 return files

func export_portable_snapshot(new_directory: String, garden_id: String) -> bool:
 if SaveIO.handles(save_root): return fail("Encrypted active state uses the encrypted working-store export; plaintext ZIP export is disabled.")
 # Explicit companion-tool boundary. No Python subprocess, secret command-line
 # argument or automatic at-rest encryption claim. Call synchronously on main.
 if busy or garden_id.length() != 32 or not garden_id.is_valid_hex_number(false) or garden_id != garden_id.to_lower():
  return fail("Portable snapshot needs an explicit permanent Garden ID.")
 var target := ProjectSettings.globalize_path(new_directory).simplify_path()
 var active := ProjectSettings.globalize_path(save_root).simplify_path().trim_suffix("/")
 if not target.is_absolute_path() or target == active or target.begins_with(active+"/"):
  return fail("Choose a new export directory outside your active save folder.")
 var profiles := Profiles.new().read()
 if profiles.is_empty() or profiles.active.is_empty(): return fail("Choose a named local profile before portable export.")
 var selected: Dictionary = {}
 for profile in profiles.profiles:
  if profile.id == profiles.active: selected = profile
 if selected.is_empty(): return fail("The active profile could not be identified.")
 # Directory acquisition is exclusive: an existing destination is never reused.
 if DirAccess.make_dir_absolute(target) != OK: return fail("Portable export needs a new directory.")
 if not save():
  DirAccess.remove_absolute(target)
  return false
 if Profiles.new().read() != profiles or Profiles.save_root() != save_root:
  return fail("The active profile changed during checkpoint. Existing saves were kept.")
 # Only a single game process may write this legacy profile during export.
 # save() and capture run synchronously without yielding to market/avatar/ground
 # mutations. Their existing schemas stay intact. Profile identity joins them.
 var contents := {}
 for name in _checkpoint_files():
  var bytes := FileAccess.get_file_as_bytes(save_root+name)
  if bytes.is_empty(): return fail("Portable snapshot could not read every checkpoint file.")
  contents[name] = bytes
 contents["portable-profile.json"] = JSON.stringify({"version":1,"garden_id":garden_id,"local_profile_id":selected.id,"display_name":selected.name}).to_utf8_buffer()
 var archive := target+"/snapshot.tmp"
 var zip := ZIPPacker.new()
 if zip.open(archive) != OK: return fail("Portable snapshot could not be opened.")
 for name in contents:
  if zip.start_file(name) != OK or zip.write_file(contents[name]) != OK or zip.close_file() != OK:
   zip.close()
   return fail("Portable snapshot could not be completed.")
 if zip.close() != OK: return fail("Portable snapshot could not be completed.")
 var check := ZIPReader.new()
 if check.open(archive) != OK: return fail("Portable snapshot could not be verified.")
 for name in contents:
  if check.read_file(name) != contents[name]:
   check.close()
   return fail("Portable snapshot verification failed.")
 check.close()
 if DirAccess.rename_absolute(archive,target+"/snapshot.zip") != OK: return fail("Portable snapshot could not be published.")
 return true
