extends RefCounted
## Atomic local economy/inventory/placement snapshot. No real-money purchases.
const Stack := preload("res://features/market/stack_rules.gd")
const Growth := preload("res://features/market/plant_growth.gd")
const Catalog := preload("res://features/market/catalog.gd")
const Profiles := preload("res://features/profiles/local_profiles.gd")
const Harvest := preload("res://features/market/plant_harvest.gd")
const STARTING_RUNES := 1250
const MAX_OBSERVATIONS := 200
var path: String
var data := {"version":1,"runes":STARTING_RUNES,"owned":{},"favorites":[],"placed":[]}
var last_error := ""
var readable := true
# A live estate supplies its ownership policy here. Legacy tools remain usable
# without a world; verified/global authority never comes from this local store.
var authorize_area: Callable

static func valid_area(area: String) -> bool:
	return area in ["garden", "courtyard", "garden_02", "garden_03", "garden_04", "garden_05", "garden_06", "garden_07", "garden_08", "garden_09"]

static func garden_index(area: String) -> int:
	if area == "garden": return 1
	return int(area.trim_prefix("garden_")) if valid_area(area) and area != "courtyard" else 0

static func area_label(area: String) -> String:
	return "Inner circle" if area == "courtyard" else "Garden %02d" % garden_index(area)

func can_edit_area(area: String) -> bool:
	return valid_area(area) and (not authorize_area.is_valid() or bool(authorize_area.call(area)))
# Tests may supply a clock per store; gameplay always defaults to real UTC.
var _clock: Callable

func _init(save_path: String = "", clock: Callable = Callable()) -> void:
	_clock = clock
	path = Profiles.save_root()+"market.json" if save_path.is_empty() else save_path
	if not FileAccess.file_exists(path): return
	var file := FileAccess.open(path,FileAccess.READ)
	var parser := JSON.new()
	if file == null or file.get_length() > 2000000:
		readable = false
	elif parser.parse(file.get_as_text()) != OK or not _valid(parser.data):
		readable = false
	else:
		data = parser.data
	if not readable: last_error = "Your market save could not be read. It has been kept unchanged."

func now() -> int:
	return int(_clock.call()) if _clock.is_valid() else int(Time.get_unix_time_from_system())

func _valid(value: Variant) -> bool:
	if not value is Dictionary or value.get("version") != 1: return false
	if not _whole(value.get("runes"),0,10000000): return false
	if not value.get("owned") is Dictionary or not value.get("placed") is Array or not value.get("favorites") is Array: return false
	if value.placed.size() > 500 or value.favorites.size() > 6: return false
	var observations = value.get("observations", [])
	if not observations is Array or observations.size() > MAX_OBSERVATIONS: return false
	for observation in observations:
		if not observation is Dictionary or observation.get("kind") not in ["water", "harvest"]: return false
		if not observation.get("plant") is String or not Growth.PLANTS.has(observation.plant): return false
		if not _whole(observation.get("at"), 1, 253402300799): return false
	var harvest_stock = value.get("harvest_stock", {})
	if not harvest_stock is Dictionary: return false
	for species in harvest_stock:
		if not Harvest.CROPS.has(species) or not _whole(harvest_stock[species], 0, 999): return false
	var bag = value.get("bag_growth",{})
	if not bag is Dictionary: return false
	for id in bag:
		if Growth.species(id).is_empty() or not bag[id] is Array or bag[id].size() > int(value.owned.get(id,0)): return false
		for age in bag[id]:
			if not (age is int or age is float) or not is_finite(float(age)) or age < 0 or age >= 100000: return false
	for id in value.owned:
		if Catalog.by_id(id).is_empty() or not _whole(value.owned[id],0,999): return false
	var seen := {}
	for id in value.favorites:
		if not id is String or Catalog.by_id(id).is_empty() or seen.has(id): return false
		seen[id] = true
	for placement in value.placed:
		if not placement is Dictionary or not Catalog.placeable(Catalog.by_id(str(placement.get("id","")))): return false
		if not valid_area(str(placement.get("area","garden"))): return false
		if placement.has("growth") and (Growth.species(placement.id).is_empty() or not Growth.valid_record(placement.growth)): return false
		if placement.has("last_watered_at"):
			if Growth.species(placement.id).is_empty() or not _whole(placement.last_watered_at, 1, 253402300799): return false
		if placement.has("last_harvested_at"):
			if not placement.has("growth") or not Harvest.CROPS.has(Growth.species(placement.id)): return false
			if not _whole(placement.last_harvested_at, 1, 253402300799): return false
		for key in ["elevation","ground_y"]:
			if placement.has(key):
				var value_at_key = placement[key]
				if not (value_at_key is int or value_at_key is float) or not is_finite(float(value_at_key)): return false
		for key in ["x","z","angle"]:
			var n = placement.get(key)
			if not (n is int or n is float) or not is_finite(float(n)) or absf(float(n)) > 1000: return false
	return Stack.valid_graph(value.placed)

func _whole(value: Variant, low: int, high: int) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value) == floor(float(value)) and value >= low and value <= high

func count(id: String) -> int:
	return int(data.owned.get(id,0))

func total_owned(id: String) -> int:
	var total := count(id)
	for placement in data.placed:
		if placement.id == id: total += 1
	return total

func buy(id: String) -> bool:
	var item := Catalog.by_id(id)
	if item.is_empty() or not item.get("available",true): return _fail("This item is not available yet.")
	if count(id) >= 999: return _fail("Your backpack has enough of this item.")
	var cost := Catalog.rune_cost(item)
	if int(data.runes) < cost: return _fail("You need %d Runes for this item." % cost)
	var next := data.duplicate(true)
	next.runes -= cost
	next.owned[id] = count(id)+1
	return _commit(next)

func favorite(id: String) -> bool:
	if Catalog.by_id(id).is_empty(): return false
	var next := data.duplicate(true)
	if next.favorites.has(id): next.favorites.erase(id)
	elif next.favorites.size() < 6: next.favorites.append(id)
	else: return _fail("Your six common-item slots are full. Unpin one first.")
	return _commit(next)

func place(id: String, point: Vector2, angle: float, area: String = "garden", elevation: float = 0.0, supports: Array = [], ground_y: float = 0.0) -> bool:
	if not can_edit_area(area): return _fail("Choose an owned area of your estate.")
	var item := Catalog.by_id(id)
	if not Catalog.placeable(item): return _fail("Choose a plant or decoration.")
	if Catalog.rune_cost(item) > 0 and count(id) == 0: return _fail("Buy this item before placing it.")
	if id == Catalog.ATRIUM.ID and (garden_index(area) == 0 or elevation != 0 or not supports.is_empty()):
		return _fail("Place the greenhouse on level ground in an owned garden.")
	if data.placed.size() >= 500: return _fail("This local garden has reached its item limit.")
	var next := data.duplicate(true)
	next.owned[id] = maxi(0,count(id)-1)
	var placement := {"id":id,"x":point.x,"z":point.y,"angle":angle,"area":area,"uid":Crypto.new().generate_random_bytes(12).hex_encode(),"ground_y":ground_y}
	if elevation > 0:
		placement.elevation = elevation
		placement.supports = supports.duplicate()
	var growth := Growth.new_record(id,now())
	var bag: Dictionary = next.get("bag_growth",{}).duplicate(true)
	if not growth.is_empty() and bag.has(id) and not bag[id].is_empty():
		growth.initial_age_days = bag[id].pop_front()
		growth.observed_age_days = growth.initial_age_days
	next.bag_growth = bag
	if not growth.is_empty(): placement.growth = growth
	next.placed.append(placement)
	return _commit(next)

func ensure_placement_ids(sample_ground: Callable) -> bool:
	var next: Dictionary = data.duplicate(true)
	var changed := false
	for record in next.placed:
		if not record.has("uid"):
			record.uid = Crypto.new().generate_random_bytes(12).hex_encode()
			changed = true
		if not record.has("ground_y"):
			record.ground_y = sample_ground.call(record)
			changed = true
	return _commit(next) if changed else readable

func water(index: int) -> bool:
	if not readable: return false
	if index < 0 or index >= data.placed.size() or Growth.species(data.placed[index].id).is_empty():
		return _fail("Choose a living plant in your garden.")
	if not can_edit_area(str(data.placed[index].get("area", "garden"))): return _fail("This garden is not owned by your estate.")
	var now := int(now())
	if now <= int(data.placed[index].get("last_watered_at", 0)):
		return _fail("Watering is already recorded at a later or equal time.")
	var next := data.duplicate(true)
	next.placed[index].last_watered_at = now
	_observe(next, "water", Growth.species(next.placed[index].id), now)
	return _commit(next)

func harvest(index: int) -> bool:
	if not readable: return false
	if index < 0 or index >= data.placed.size():
		return _fail("Choose a living plant in your garden.")
	var placement: Dictionary = data.placed[index]
	if not can_edit_area(str(placement.get("area", "garden"))): return _fail("This garden is not owned by your estate.")
	var now := int(now())
	var reason := Harvest.status(placement, now)
	if not reason.is_empty(): return _fail(reason)
	var species := Growth.species(placement.id)
	var next := data.duplicate(true)
	var stock: Dictionary = next.get("harvest_stock", {})
	var quantity := int(stock.get(species, 0)) + int(Harvest.CROPS[species].quantity)
	if quantity > 999: return _fail("This harvest stack is full.")
	stock[species] = quantity
	next.harvest_stock = stock
	next.placed[index].last_harvested_at = now
	_observe(next, "harvest", species, now)
	return _commit(next)

func _observe(next: Dictionary, kind: String, plant: String, timestamp: int) -> void:
	var observations: Array = next.get("observations", [])
	if observations.size() == MAX_OBSERVATIONS:
		observations.pop_front()
	observations.append({"kind": kind, "plant": plant, "at": timestamp})
	next.observations = observations

func sell_harvest(species: String) -> bool:
	if not readable: return false
	var stock: Dictionary = data.get("harvest_stock", {})
	if not Harvest.CROPS.has(species) or int(stock.get(species, 0)) == 0:
		return _fail("There is none of this harvest in your backpack.")
	var value := int(Harvest.CROPS[species].runes)
	if int(data.runes) + value > 10000000: return _fail("Your Rune balance is full.")
	var next := data.duplicate(true)
	next.harvest_stock[species] -= 1
	next.runes += value
	return _commit(next)

func retrieve(index: int) -> bool:
	if index < 0 or index >= data.placed.size(): return false
	if not can_edit_area(str(data.placed[index].get("area", "garden"))): return _fail("This garden is not owned by your estate.")
	var uid: String = data.placed[index].get("uid","")
	for record in data.placed:
		if not uid.is_empty() and record.get("supports",[]).has(uid):
			return _fail("Remove the pieces above this support first.")
	var id: String = data.placed[index].id
	var plant := Growth.species(id)
	var age := -1.0
	if not plant.is_empty():
		age = Growth.age_days(data.placed[index],now())
		var stage: int = Growth.state(plant,age).stage
		# Bag stacks preserve the achieved stage; young plants never become mature on pickup.
		id = Catalog.stage_id(id,stage if stage != 1 else 0)
	if count(id) >= 999: return _fail("This backpack stack is full.")
	var next := data.duplicate(true)
	next.placed.remove_at(index)
	next.owned[id] = count(id)+1
	if age >= 0:
		next.bag_growth = next.get("bag_growth",{}).duplicate(true)
		if not next.bag_growth.has(id): next.bag_growth[id] = []
		next.bag_growth[id].append(age)
	return _commit(next)

func _fail(message: String) -> bool:
	last_error = message
	return false

func _commit(next: Dictionary) -> bool:
	if not readable: return false
	if not _valid(next): return _fail("The change could not be saved.")
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir())) != OK: return _fail("The save folder could not be created.")
	var file := FileAccess.open(path+".tmp",FileAccess.WRITE)
	if file == null: return _fail("Your purchase could not be saved. No Runes were spent.")
	file.store_string(JSON.stringify(next))
	file.flush()
	var error := file.get_error()
	file.close()
	if error != OK or DirAccess.rename_absolute(ProjectSettings.globalize_path(path+".tmp"),ProjectSettings.globalize_path(path)) != OK:
		return _fail("The change could not be saved. Your previous save is unchanged.")
	data = next
	last_error = ""
	return true
