extends SceneTree
const Estate := preload("res://features/estate/estate_store.gd")
var checks := 0

func _initialize() -> void: call_deferred("verify")

func check(condition: bool, reason: String) -> void:
	assert(condition, reason)
	checks += 1

func write(path: String, value: Variant) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(value if value is String else JSON.stringify(value))
	file.close()

func verify() -> void:
	# Always run with isolated XDG_DATA_HOME. No production profile paths are touched.
	for index in range(1, 10):
		var starter := Estate.new("user://estate-tests/starter-%02d/" % index)
		var id := "Garden_%02d" % index
		check(starter.select_starting(id), "Each wedge must be freely selectable: " + id)
		check(starter.owned_parcels() == [id] and not starter.select_starting(id), "Exactly one free grant for " + id)
	var estate := Estate.new("user://estate-tests/fresh/")
	check(estate.readable, estate.last_error)
	check(estate.data.parcels.size() == 9 and estate.owned_parcels().is_empty(), "A new estate has exactly nine unowned wedges")
	check(estate.data.selected_starting_id.is_empty(), "Exploration cannot claim land")
	check(FileAccess.file_exists(estate.path), "Estate identity persists before selection")
	var identity: String = estate.data.estate_id
	check(Estate.new("user://estate-tests/fresh/").data.estate_id == identity, "Estate identity is stable across reload")
	check(not estate.acquire("Garden_02"), "Free selection comes before acquisition")
	check(not estate.select_starting("Garden_10"), "No terrain beyond original nine can be acquired")
	check(estate.select_starting("Garden_09"), estate.last_error)
	check(estate.owns("Garden_09") and not estate.owns("Garden_01"), "Any of the nine can be selected")
	check(not estate.select_starting("Garden_01"), "Free grant is single use")
	check(not estate.acquire("Garden_01") and estate.data.local_test_runes == 0, "Insufficient test currency is atomic")
	check(not estate.grant_test_runes(-1), "Negative grants are rejected")
	check(estate.grant_test_runes(500), estate.last_error)
	check(estate.acquire("Garden_01"), estate.last_error)
	check(estate.data.local_test_runes == 400, "Purchase deducts only separate local test currency")
	check(not estate.acquire("Garden_01") and estate.data.local_test_runes == 400, "Duplicate purchase cannot spend twice")
	check(not estate.set_boundary("Garden_01", "Garden_02", true), "Unowned neighbor blocks boundary edit")
	check(estate.set_boundary("Garden_09", "Garden_01", true), estate.last_error)
	check(estate.boundary_removed("Garden_01", "Garden_09"), "Circular wrap boundary is shared")
	check(not estate.set_boundary("Garden_01", "Garden_03", true), "Nonadjacent boundaries are rejected")
	check(estate.set_boundary("Garden_09", "Garden_01", false), estate.last_error)
	check(not estate.boundary_removed("Garden_09", "Garden_01"), "A shared boundary can be restored")
	for index in range(2, 9):
		if estate.data.local_test_runes < Estate.PARCEL_PRICE: check(estate.grant_test_runes(), estate.last_error)
		check(estate.acquire("Garden_%02d" % index), estate.last_error)
	check(estate.owned_parcels().size() == 9, "All nine wedges belong to one estate")
	var reopened := Estate.new("user://estate-tests/fresh/")
	check(Estate._same(reopened.data, estate.data), "All ownership and balance survive reload")
	var other := Estate.new("user://estate-tests/other/")
	check(other.data.estate_id != identity and other.owned_parcels().is_empty(), "Profile roots have isolated land")
	check(other.data.player_id != estate.data.player_id, "Estate and player identities are independently scoped")
	check(Estate.context_for_parcel("Garden_01") == Estate.LEGACY_CONTEXT, "Landscaping context remains compatible")

	var legacy_root := "user://estate-tests/legacy/"
	var legacy := {"version": 1, "runes": 1234, "owned": {"rose": 2}, "favorites": [], "placed": [{"id": "rose", "area": "garden", "uid": "original-id", "x": 0, "z": 60, "angle": 0, "growth": {"started_at": 1700000000, "initial_age_days": 2.5, "observed_age_days": 17.25}}]}
	var original := JSON.stringify(legacy, "  ") + "\n"
	write(legacy_root + "market.json", original)
	write(legacy_root + "session.json", {"version": 1, "position": [0, .1, 18], "saved_at": 1700000000})
	var ground := {"schema_version": 1, "context_id": Estate.LEGACY_CONTEXT, "owner_id": "local-demo", "world_seed": 20261013, "cells": [], "styles": []}
	write(legacy_root + "ground_cover/" + Estate.LEGACY_CONTEXT + ".json", ground)
	var migrated := Estate.new(legacy_root)
	check(migrated.readable, migrated.last_error)
	check(migrated.owns("Garden_01") and migrated.owned_parcels().size() == 1, "Known legacy editing scope is preserved")
	check(migrated.data.world_seed == 20261013 and migrated.data.local_test_runes == 0, "Terrain/weather seed retained; legacy Runes cannot mint test land funds")
	check(FileAccess.get_file_as_string(legacy_root + "market.json") == original, "Original placement and growth bytes are untouched")
	check(FileAccess.get_file_as_string(legacy_root + "estate-migration-original/market.json") == original, "Migration recovery copy preserves exact original bytes")
	check(JSON.parse_string(FileAccess.get_file_as_string(legacy_root + "estate-migration-original/manifest.json")).files.has("market.json"), "Recovery manifest includes market source")
	check(Estate._same(Estate.new(legacy_root).data, migrated.data), "Migration is idempotent")
	check(migrated.grant_test_runes(), migrated.last_error)
	check(FileAccess.get_file_as_string(legacy_root + "estate-migration-original/market.json") == original, "Later purchases cannot rotate away migration originals")
	var corrupt_root := "user://estate-tests/corrupt-legacy/"
	write(corrupt_root + "market.json", "{truncated")
	var corrupt := Estate.new(corrupt_root)
	check(not corrupt.readable and not corrupt.save(), "Corrupt legacy sources fail closed")
	check(not FileAccess.file_exists(corrupt.path) and FileAccess.get_file_as_string(corrupt_root + "market.json") == "{truncated", "Corrupt sources are not replaced")
	var newer_root := "user://estate-tests/newer/"
	write(newer_root + "market.json", {"version": 2, "runes": 0, "owned": {}, "placed": [], "favorites": []})
	check(not Estate.new(newer_root).readable and not FileAccess.file_exists(newer_root + "estate.json"), "Unknown legacy versions remain unchanged")

	var stale := Estate.new("user://estate-tests/fresh/")
	check(estate.grant_test_runes(), estate.last_error)
	var saved_after_grant := FileAccess.get_file_as_bytes(estate.path)
	check(not stale.grant_test_runes(), "Stale reader cannot overwrite another completed grant")
	check(FileAccess.get_file_as_bytes(estate.path) == saved_after_grant, "Stale reader preserves current checkpoint")
	var old_bytes := FileAccess.get_file_as_bytes(estate.path)
	write(estate.path, "{damaged estate")
	check(not estate.grant_test_runes(), "A running writer refuses to overwrite damaged primary")
	var broken := Estate.new("user://estate-tests/fresh/")
	check(not broken.readable, "Damaged estate loads read-only")
	check(broken.recover_previous(), broken.last_error)
	check(broken.readable and Estate.new("user://estate-tests/fresh/").readable, "Explicit recovery restores validated previous checkpoint")
	var rejected := false
	for name in DirAccess.get_files_at("user://estate-tests/fresh"):
		if name.begins_with("estate.json.rejected-"):
			rejected = FileAccess.get_file_as_string("user://estate-tests/fresh/" + name) == "{damaged estate"
	check(rejected, "Recovery preserves rejected primary for inspection")
	var unsupported = JSON.parse_string(old_bytes.get_string_from_utf8())
	unsupported.version = 99
	write(estate.path, unsupported)
	var future := Estate.new("user://estate-tests/fresh/")
	check(not future.readable and not future.select_starting("Garden_01"), "Newer estate versions cannot be overwritten")
	check(JSON.parse_string(FileAccess.get_file_as_string(estate.path)).version == 99, "Unsupported estate bytes remain untouched")
	var partial_root := "user://estate-tests/partial/"
	write(partial_root + "market.json", legacy)
	write(partial_root + "estate-migration-original/market.json", JSON.stringify(legacy))
	var partial := Estate.new(partial_root)
	check(partial.readable and partial.owns("Garden_01"), "Interrupted backup resumes without duplicate grants")
	var conflict_root := "user://estate-tests/conflict/"
	write(conflict_root + "market.json", legacy)
	write(conflict_root + "estate-migration-original/market.json", "old independent bytes")
	var conflict := Estate.new(conflict_root)
	check(not conflict.readable and not FileAccess.file_exists(conflict.path), "Conflicting recovery copies require explicit recovery")
	check(FileAccess.get_file_as_string(conflict_root + "estate-migration-original/market.json") == "old independent bytes", "Conflicting backups are preserved")
	var failed_root := "user://estate-tests/failed-write/"
	write(failed_root + "estate.json.tmp", "temporary blocker")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(failed_root + "estate.json.tmp"))
	DirAccess.make_dir_absolute(ProjectSettings.globalize_path(failed_root + "estate.json.tmp"))
	var failed := Estate.new(failed_root)
	check(not failed.readable and not FileAccess.file_exists(failed.path), "Failed atomic write does not report a created estate")
	var profiles := preload("res://features/profiles/local_profiles.gd").new()
	check(profiles.read().profiles.is_empty(), "Use isolated XDG_DATA_HOME for profile switching checks")
	var first_profile: String = profiles.create("First estate profile")
	check(not first_profile.is_empty(), profiles.last_error)
	var first_store := Estate.new()
	check(first_store.select_starting("Garden_04"), first_store.last_error)
	var first_profile_bytes := FileAccess.get_file_as_bytes(first_store.path)
	check(not profiles.create("Second estate profile").is_empty(), profiles.last_error)
	check(not first_store.owns("Garden_04"), "Old model cannot authorize land after active profile changes")
	check(not first_store.grant_test_runes() and not first_store.save(), "Old model cannot mutate former profile after active profile changes")
	check(FileAccess.get_file_as_bytes(first_store.path) == first_profile_bytes, "Switching profiles cannot alter the former profile checkpoint")
	var second_store := Estate.new()
	check(second_store.owned_parcels().is_empty(), "New active profile has its own unselected estate")
	check(profiles.activate(first_profile) and first_store.owns("Garden_04"), "Returning to the original profile restores its authorization")
	print("PASS: %d estate ownership, local test Rune, migration, atomicity and recovery checks" % checks)
	quit()
