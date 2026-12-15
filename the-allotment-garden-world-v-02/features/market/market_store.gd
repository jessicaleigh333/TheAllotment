extends RefCounted
const Designs := preload("res://features/market/designs.gd")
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
var official_snapshot := {}
# Per-store fixture clock only; production defaults to real device UTC.
var _clock: Callable

func _init(save_path: String = "", clock: Callable = Callable()) -> void:
	_clock = clock
	path = Profiles.save_root()+"market.json" if save_path.is_empty() else save_path
	Catalog.refresh_designs({})
	official_snapshot = Catalog.official.duplicate(true)
	if not FileAccess.file_exists(path): return
	var file := FileAccess.open(path,FileAccess.READ)
	var parser := JSON.new()
	if file == null or file.get_length() > 2000000:
		readable = false
	elif parser.parse(file.get_as_text()) != OK or not _valid(parser.data):
		readable = false
	else:
		data = parser.data
		Catalog.refresh_designs(data.get("designs",{}))
	if not readable: last_error = "Your market save could not be read. It has been kept unchanged."

func now() -> int:
	return int(_clock.call()) if _clock.is_valid() else int(Time.get_unix_time_from_system())

func reopen():
	return get_script().new(path,_clock)

func _valid(value: Variant, pending_id: String = "", pending_recipe: Dictionary = {}) -> bool:
	var previous := Designs.active
	if value is Dictionary and value.get("designs",{}) is Dictionary:
		Designs.active = value.get("designs",{}).duplicate(true)
		Designs.active.merge(Catalog.official,true)
		if not pending_id.is_empty(): Designs.active[pending_id] = pending_recipe
	var result := _validate_snapshot(value)
	Designs.active = previous
	return result

func _validate_snapshot(value: Variant) -> bool:
	if not value is Dictionary or value.get("version") != 1: return false
	var recipes = value.get("designs",{})
	if not recipes is Dictionary: return false
	if not _whole(value.get("foraging",0),0,60): return false
	for key in ["apiary","stall"]:
		if not value.get(key,false) is bool: return false
	for key in ["pours","sales","batches"]:
		if not _whole(value.get(key,0),0,10000000): return false
	if not value.get("receipts",[]) is Array: return false
	for entry in value.get("receipts",[]):
		if not entry is String: return false
	var sources := {"candle":true}
	sources.merge(Catalog.SUPPLIES)
	for source in Catalog.ITEMS:
		sources[source.id] = true
		if source.category=="Plants":
			for suffix in ["@seed","@seedling","@young"]: sources[source.id+suffix] = true
	for key in recipes:
		if key.begins_with("design_"): sources[key] = true
	for key in Catalog.official: sources[key] = true
	for key in recipes:
		if not Designs.valid(key,recipes[key],sources) or recipes[key].template.begins_with("design_"): return false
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
	if not value.get("adopted",{}) is Dictionary: return false
	for uid in value.get("adopted",{}):
		if not uid is String or uid.length()!=24 or not uid.is_valid_hex_number(): return false
	var seen := {}
	for id in value.favorites:
		if not id is String or Catalog.by_id(id).is_empty() or seen.has(id): return false
		seen[id] = true
	for placement in value.placed:
		if not placement is Dictionary or not Catalog.placeable(Catalog.by_id(str(placement.get("id","")))): return false
		if placement.get("area","garden") not in ["garden","courtyard"]: return false
		if placement.has("soil_y") and Growth.species(placement.id).is_empty(): return false
		if placement.has("growth") and (Growth.species(placement.id).is_empty() or not Growth.valid_record(placement.growth)): return false
		if not placement.get("indoor",false) is bool: return false
		if placement.has("tint") and (not placement.tint is String or not Color.html_is_valid(placement.tint)): return false
		if not _whole(placement.get("moisture",50),0,100): return false
		if placement.has("last_watered_at"):
			if Growth.species(placement.id).is_empty() or not _whole(placement.last_watered_at, 1, 253402300799): return false
		if placement.has("last_harvested_at"):
			if not placement.has("growth") or not Harvest.CROPS.has(Growth.species(placement.id)): return false
			if not _whole(placement.last_harvested_at, 1, 253402300799): return false
		for key in ["elevation","ground_y","soil_y"]:
			if placement.has(key):
				var value_at_key = placement[key]
				if not (value_at_key is int or value_at_key is float) or not is_finite(float(value_at_key)): return false
		for key in ["x","z","angle"]:
			var n = placement.get(key)
			if not (n is int or n is float) or not is_finite(float(n)) or absf(float(n)) > 1000: return false
	var pots := {}
	for record in value.placed:
		if Designs.source(record.id)=="planter" and record.has("uid"): pots[record.uid] = record
	for record in value.placed:
		if not record.has("pot"): continue
		if not record.pot is String or not pots.has(record.pot) or not record.has("soil_y"): return false
		var pot: Dictionary = pots[record.pot]
		if record.get("area","garden")!=pot.get("area","garden") or Vector2(record.x-pot.x,record.z-pot.z).length()>.161: return false
		pots.erase(record.pot)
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

func save_design(recipe: Dictionary, id: String = "", expected_revision: Variant = null) -> String:
	if not readable:
		last_error = "Your existing inventory is unreadable and has been kept unchanged."
		return ""
	if not Catalog.official_error.is_empty():
		last_error = Catalog.official_error
		return ""
	if not id.is_empty() and (Catalog.by_id(id).is_empty() or Designs.source(id)!=recipe.get("template")):
		last_error = "The source template cannot be changed when editing an existing item."
		return ""
	var next := data.duplicate(true)
	if not id.is_empty():
		var known := Catalog.source_ids()
		for key in Designs.active: known[key] = true
		if not Designs.valid(id,recipe,known):
			last_error = "Check name, category, dimensions, template and ingredients."
			return ""
		# A catalog edit must not make this garden's support graph unreadable.
		if not _valid(next,id,recipe):
			last_error = "This edit would invalidate placed items or their supports. Move attached items or reduce the dimensions before saving."
			return ""
	var authored := Catalog.Authoring.new()
	var expected: String = Catalog.Authoring.revision(official_snapshot.get(id,{})) if expected_revision==null else str(expected_revision)
	var saved := authored.save(recipe,id,expected,Catalog.source_ids())
	if saved.is_empty():
		last_error = authored.error
		return ""
	Catalog.refresh_designs(data.get("designs",{}))
	official_snapshot = Catalog.official.duplicate(true)
	# Catalog persistence succeeds independently of the optional inventory copy.
	if id.is_empty(): next.owned[saved] = 1
	if recipe.get("template")=="planter" and recipe.has("height") and (recipe.height is int or recipe.height is float):
		for pot in next.placed:
			if pot.id!=saved or not pot.has("uid"): continue
			for child in next.placed:
				if child.get("pot","")==pot.uid: child.soil_y = Stack.bottom_y(pot)+recipe.height*.86
	if not _commit(next): last_error = "Official catalog saved. Inventory could not be updated: "+last_error+" Reopen the Market to acquire the item."
	return saved

func craft(id: String) -> bool:
	var inputs: Dictionary = Catalog.by_id(id).get("ingredients",{})
	if inputs.is_empty() or count(id)>=999: return _fail("Choose a recipe with ingredients and space in the Backpack.")
	var next := data.duplicate(true)
	for input in inputs:
		if count(input)<inputs[input]: return _fail("Missing "+Catalog.by_id(input).name)
		next.owned[input] -= int(inputs[input])
		var ages: Array = next.get("bag_growth",{}).get(input,[])
		while ages.size()>next.owned[input]: ages.pop_back()
	next.owned[id] = count(id)+1
	if Designs.source(id)=="candle": next.pours = int(next.get("pours",0))+1
	return _commit(next)

func harvest_hive() -> bool:
	if not data.get("apiary",false) or data.get("foraging",0)<60: return _fail("The colony needs more foraging time.")
	var next := data.duplicate(true)
	next.foraging = 0
	for id in ["honey","wax"]:
		if count(id)>=999: return _fail("Make space in the Backpack.")
		next.owned[id] = count(id)+1
	next.batches = int(next.get("batches",0))+1
	return _commit(next)

func sell_local(id: String) -> bool:
	if not data.get("stall",false) or count(id)<1: return _fail("Open a stall and choose an item in stock.")
	if id not in ["honey","candle"] and not id.begins_with("design_"): return _fail("Select a finished product.")
	var item := Catalog.by_id(id)
	var price := int(item.price) if item.has("template") else (4 if id=="honey" else 8)
	if price<1 or data.runes+price>10000000: return _fail("Check the product price and Rune balance.")
	var next := data.duplicate(true)
	next.owned[id] -= 1
	var ages: Array = next.get("bag_growth",{}).get(id,[])
	if ages.size()>next.owned[id]: ages.pop_back()
	next.runes += price
	next.sales = int(next.get("sales",0))+1
	if not next.has("receipts"): next.receipts = []
	next.receipts.append("#%d · %s · +%d Runes" % [next.sales,item.name,price])
	if next.receipts.size()>50: next.receipts.pop_front()
	return _commit(next)

func buy(id: String) -> bool:
	if id in ["honey","candle"]: return _fail("Harvest or craft this product.")
	var item := Catalog.by_id(id)
	if item.is_empty() or not item.get("available",true): return _fail("This item is not available yet.")
	if count(id) >= 999: return _fail("Your backpack has enough of this item.")
	var next := data.duplicate(true)
	var cost := Catalog.purchase_cost(item)
	if cost>next.runes: return _fail("Not enough Runes.")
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

func place(id: String, point: Vector2, angle: float, area: String = "garden", elevation: float = 0.0, supports: Array = [], ground_y: float = 0.0, soil: Dictionary = {}) -> bool:
	if not Catalog.placeable(Catalog.by_id(id)): return _fail("Choose a plant or decoration.")
	if Catalog.requires_stock(Catalog.by_id(id)) and count(id)<1: return _fail("Buy or return this item to the Backpack before planting or placing it.")
	if data.placed.size() >= 500: return _fail("This local garden has reached its item limit.")
	var next := data.duplicate(true)
	next.owned[id] = maxi(0,count(id)-1)
	var placement := {"id":id,"x":point.x,"z":point.y,"angle":angle,"area":area,"uid":Crypto.new().generate_random_bytes(12).hex_encode(),"ground_y":ground_y}
	placement.merge(soil)
	if Designs.source(id)=="planter": placement.open_pot = true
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

func adopt(record: Dictionary) -> bool:
	var next := data.duplicate(true)
	if not next.has("adopted"): next.adopted = {}
	if next.adopted.has(record.uid): return false
	next.adopted[record.uid] = true
	next.placed.append(record.duplicate(true))
	return _commit(next)

func water(index: int) -> bool:
	if not readable: return false
	if index < 0 or index >= data.placed.size() or Growth.species(data.placed[index].id).is_empty():
		return _fail("Choose a living plant in your garden.")
	var now := int(now())
	if now <= int(data.placed[index].get("last_watered_at", 0)):
		return _fail("Watering is already recorded at a later or equal time.")
	var next := data.duplicate(true)
	next.placed[index].last_watered_at = now
	next.placed[index].moisture = 100
	_observe(next, "water", Growth.species(next.placed[index].id), now)
	return _commit(next)

func harvest(index: int) -> bool:
	if not readable: return false
	if index < 0 or index >= data.placed.size():
		return _fail("Choose a living plant in your garden.")
	var placement: Dictionary = data.placed[index]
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

func root_basil_cutting() -> bool:
	if data.get("harvest_stock",{}).get("basil",0)<1: return _fail("Harvest a basil sprig first.")
	var id := "basil@seedling"
	if count(id)>=999: return _fail("Make space in the Backpack.")
	var next := data.duplicate(true)
	next.harvest_stock.basil -= 1
	next.owned[id] = count(id)+1
	return _commit(next)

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
	var uid: String = data.placed[index].get("uid","")
	for record in data.placed:
		if not uid.is_empty() and (record.get("supports",[]).has(uid) or record.get("pot","")==uid):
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
	var serialized := JSON.stringify(next)
	if serialized.to_utf8_buffer().size()>2000000:
		file.close()
		return _fail("The local garden save is full.")
	file.store_string(serialized)
	file.flush()
	var error := file.get_error()
	file.close()
	if error != OK or DirAccess.rename_absolute(ProjectSettings.globalize_path(path+".tmp"),ProjectSettings.globalize_path(path)) != OK:
		return _fail("The change could not be saved. Your previous save is unchanged.")
	data = next
	Designs.active = data.get("designs",{}).duplicate(true)
	Designs.active.merge(Catalog.official,true)
	last_error = ""
	return true
