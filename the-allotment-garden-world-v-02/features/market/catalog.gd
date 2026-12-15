extends RefCounted
const Designs := preload("res://features/market/designs.gd")
const Growth := preload("res://features/market/plant_growth.gd")
const MasterIndex := preload("res://features/item_catalog/master_catalog.gd")
const Authoring := preload("res://features/item_catalog/authoring_store.gd")
static var official := {}
static var official_error := ""
static var _designs_loaded := false
static var _source_index := {}
const ATLAS := preload("res://features/market/item_atlas.png")
const BASE_ITEMS := [
	{"id":"garden_gate","name":"Wrought-iron garden gates","category":"Decor","price":0,"icon":8,"radius":1.9,"featured":true,"description":"Paired scrolling iron gates on limestone piers. Opens automatically as the gardener approaches. 3 m wide, 2 m tall."},
	{"id":"timber_gate","name":"Timber garden gates","category":"Decor","price":0,"icon":8,"radius":1.7,"description":"An arched pair of timber gates with metal hinges. Opens as the gardener approaches. 2.4 m wide, 1.3 m tall."},
	{"id":"rock_wall","name":"Rock wall · straight","category":"Decor","price":0,"icon":10,"radius":1.05,"description":"A 2 m limestone and fieldstone border with staggered stones and a coping cap. Place near another wall end to connect."},
	{"id":"rock_wall_corner","name":"Rock wall · corner","category":"Decor","price":0,"icon":10,"radius":1.45,"description":"An L-shaped 2 m corner with capped stone courses. Rotate to turn your border."},
	{"id":"rock_wall_end","name":"Rock wall · end pier","category":"Decor","price":0,"icon":10,"radius":.45,"description":"A 0.6 m square stone end pier, 1.35 m tall. Finish a border or frame an opening."},
	{"id":"sunflower","name":"Sunflower","latin":"Helianthus annuus","category":"Plants","price":25,"icon":0,"radius":.5,"season":"Summer","sun":"Full sun","water":"Moderate","description":"Golden faces and tall stems bring a sunny focal point to a border."},
	{"id":"rose","name":"Rose bush","latin":"Rosa","category":"Plants","price":35,"icon":1,"radius":.75,"season":"Summer","sun":"Full sun","water":"Moderate","description":"Soft pink blooms and rounded foliage for a romantic cottage garden."},
	{"id":"lavender","name":"Lavender","latin":"Lavandula angustifolia","category":"Plants","price":18,"icon":2,"radius":.5,"season":"Summer","sun":"Full sun","water":"Low","description":"Fragrant purple flower spikes suit sunny paths and dry borders."},
	{"id":"hydrangea","name":"Hydrangea","latin":"Hydrangea macrophylla","category":"Plants","price":45,"icon":3,"radius":.9,"season":"Summer","sun":"Part shade","water":"Regular","description":"Clouds of blue-violet flowers make a generous leafy border."},
	{"id":"cosmos","name":"Cosmos","latin":"Cosmos bipinnatus","category":"Plants","price":16,"icon":4,"radius":.5,"season":"Summer–Autumn","sun":"Full sun","water":"Moderate","description":"Airy pink flowers soften informal planting beds."},
	{"id":"daisy","name":"Daisy clump","latin":"Leucanthemum × superbum","category":"Plants","price":12,"icon":5,"radius":.45,"season":"Summer","sun":"Sun / part shade","water":"Moderate","description":"Cheerful white petals and gold centers in a compact perennial clump."},
	{"id":"sunflower_seeds","name":"Sunflower seeds","category":"Seeds","price":6,"icon":6,"radius":.5,"description":"Sow seeds and watch them develop over real days and weeks."},
	{"id":"basil_seeds","name":"Basil seeds","category":"Seeds","price":5,"icon":7,"radius":.3,"description":"Sow sweet basil and watch it develop over real days and weeks."},
	{"id":"rose_arch","name":"Climbing rose arch","category":"Decor","price":125,"icon":8,"radius":1.5,"featured":true,"description":"A timber entrance with climbing foliage and pink roses. Keep room around its posts."},
	{"id":"bench","name":"Garden bench","category":"Decor","price":180,"icon":9,"radius":1.4,"featured":true,"description":"A simple timber bench for a peaceful corner of the garden."},
	{"id":"fountain","name":"Stone garden fountain","category":"Decor","price":350,"icon":10,"radius":1.35,"featured":true,"description":"A tiered stone centerpiece with flowing streams and rippling water."},
	{"id":"lantern","name":"Garden lantern","category":"Decor","price":60,"icon":11,"radius":.35,"description":"A small brass garden lantern with a warm glowing center."},
	{"id":"trellis","name":"Flower trellis","category":"Decor","price":45,"icon":12,"radius":1.0,"featured":true,"description":"A timber lattice with climbing flowers for an informal garden backdrop."},
	{"id":"planter","name":"Terracotta planter","category":"Decor","price":28,"icon":13,"radius":.7,"description":"Plant basil, daisies or cosmos in this terracotta pot."},
	{"id":"straw_hat","name":"Flower-trimmed straw hat","category":"Avatar","price":120,"icon":14,"radius":0,"description":"Equip the gardener's existing straw hat and flower band."},
	{"id":"watering_can","name":"Watering can","category":"Tools","price":20,"icon":15,"radius":.5,"description":"A decorative metal watering can. Plant watering gameplay is not connected yet."},
	{"id":"basil","name":"Sweet basil","latin":"Ocimum basilicum","category":"Plants","price":0,"icon":7,"radius":.3,"season":"Summer","sun":"Full sun","water":"Moderate","description":"A leafy culinary herb with branching stems and paired green leaves."},
]

const CLIMBING_ITEMS := [{"id": "climbing_rose", "name": "Climbing rose", "latin": "Rosa climbing cultivar", "category": "Plants", "price": 0, "icon": 1, "radius": 0.4, "family": "Climbing vines", "description": "Pink climbing roses; up to 5 m of trained stems. Plant beside a trellis, arbor, post or column. Real elapsed days, including offline time; establishment takes months to years."}, {"id": "clematis", "name": "Clematis", "latin": "Clematis", "category": "Plants", "price": 0, "icon": 4, "radius": 0.4, "family": "Climbing vines", "description": "Purple star flowers; up to 4 m of trained stems. Plant beside a trellis, arbor, post or column. Real elapsed days, including offline time; establishment takes months to years."}, {"id": "honeysuckle", "name": "Honeysuckle", "latin": "Lonicera periclymenum", "category": "Plants", "price": 0, "icon": 5, "radius": 0.4, "family": "Climbing vines", "description": "Cream-gold flowers; up to 6 m of trained stems. Plant beside a trellis, arbor, post or column. Real elapsed days, including offline time; establishment takes months to years."}, {"id": "ivy", "name": "Climbing ivy", "latin": "Hedera helix", "category": "Plants", "price": 0, "icon": 7, "radius": 0.4, "family": "Climbing vines", "description": "Evergreen climbing foliage; up to 6 m of trained stems. Plant beside a trellis, arbor, post or column. Real elapsed days, including offline time; establishment takes months to years."}, {"id": "wisteria", "name": "Wisteria", "latin": "Wisteria sinensis", "category": "Plants", "price": 0, "icon": 2, "radius": 0.4, "family": "Climbing vines", "description": "Hanging violet flowers; up to 8 m of trained stems. Plant beside a trellis, arbor, post or column. Real elapsed days, including offline time; establishment takes months to years."}]

const WOODY_ITEMS := [{"id": "tree", "name": "English oak", "latin": "Quercus robur", "category": "Plants", "price": 0, "icon": 7, "radius": 11.5, "family": "Living trees and hedges", "description": "A spreading oak with acorn, seedling, sapling and mature stages. Representative mature size: 20 m high and 16 m wide after 50 real years. Seeds and nursery plants use the real elapsed/offline clock. Growth curves are representative estimates; conditions and cultivars vary."}, {"id": "cypress", "name": "Italian cypress", "latin": "Cupressus sempervirens", "category": "Plants", "price": 0, "icon": 7, "radius": 2.25, "family": "Living trees and hedges", "description": "A columnar evergreen with its own branching stages. Representative mature size: 15 m high and 3 m wide after 30 real years. Seeds and nursery plants use the real elapsed/offline clock. Growth curves are representative estimates; conditions and cultivars vary."}, {"id": "shrub", "name": "Common box shrub", "latin": "Buxus sempervirens", "category": "Plants", "price": 0, "icon": 7, "radius": 3.65, "family": "Living trees and hedges", "description": "An untrimmed evergreen shrub. Representative mature size: 5 m high and wide after 20 real years. Seeds and nursery plants use the real elapsed/offline clock. Growth curves are representative estimates; conditions and cultivars vary."}, {"id": "hedge", "name": "Dwarf-box hedge · five plants", "latin": "Buxus sempervirens Suffruticosa", "category": "Plants", "price": 0, "icon": 7, "radius": 1.75, "family": "Living trees and hedges", "description": "Five dwarf-box plants spaced 35 cm apart. Representative established size: 1 m high, 1.5 m across and 2.9 m along the row after 10 real years. Seeds and nursery plants use the real elapsed/offline clock. Growth curves are representative estimates; conditions and cultivars vary."}]

const ITEMS := BASE_ITEMS+CLIMBING_ITEMS+WOODY_ITEMS+preload("res://assets/garden_art/french_collection.gd").CATALOG+preload("res://assets/garden_art/roman_collection.gd").CATALOG+preload("res://assets/garden_art/enchanted_collection.gd").CATALOG+preload("res://assets/garden_art/rustic_collection.gd").CATALOG+preload("res://assets/garden_art/woodland_collection.gd").CATALOG

static func by_id(id: String) -> Dictionary:
	if not _designs_loaded: refresh_designs({})
	var item := original(Designs.source(id))
	if not item.is_empty() and Designs.active.has(id):
		var recipe: Dictionary = Designs.active[id]
		item.merge(recipe,true)
		item.id = id
		if item.radius>0 and preload("res://features/market/stack_rules.gd").can_resize(recipe.template):
			item.radius = maxf(recipe.width,recipe.depth)*.5+.05
	return item.duplicate(true)

static func source_ids() -> Dictionary:
	var result := {"candle":true}
	result.merge(SUPPLIES)
	for item in ITEMS:
		result[item.id] = true
		if item.category=="Plants":
			for suffix in ["@seed","@seedling","@young"]: result[item.id+suffix] = true
	return result

static func refresh_designs(legacy: Dictionary) -> void:
	_designs_loaded = true
	var authored := Authoring.new()
	if authored.read(source_ids()): official = authored.items
	official_error = authored.error
	# Existing personal designs remain readable. Official records take precedence.
	Designs.active = legacy.duplicate(true)
	Designs.active.merge(official,true)
	MasterIndex._default = null

const SUPPLIES := {"wick":"Cotton wick","wax":"Beeswax","honey":"Honey"}

static func original(id: String) -> Dictionary:
	if SUPPLIES.has(id):
		return {"id":id,"name":SUPPLIES[id],"category":"Tools","price":0,"icon":11,"radius":0,"description":"Local workshop ingredient."}
	if id=="candle": return {"id":"candle","name":"Pillar candle","description":"A hand-poured candle.","ingredients":{"wax":1,"wick":1},"category":"Decor","price":0,"icon":11,"radius":.12}
	if id.count("@") > 1: return {}
	var base := id.get_slice("@",0)
	var suffix := id.get_slice("@",1)
	if id.contains("@") and suffix not in ["seed","seedling","young"]: return {}
	if _source_index.is_empty(): _source_index = MasterIndex.index_sources(ITEMS)
	for source in [_source_index[base]] if _source_index.has(base) else []:
		if Growth.PLANTS.has(base) and base not in Growth.Woody.LEGACY_IDS and not Growth.Woody.valid_profile(Growth.PLANTS[base]): return {}
		if id.contains("@") and (not Growth.PLANTS.has(base) or source.category != "Plants"): return {}
		var item: Dictionary = source.duplicate(true)
		item.id = id
		var plant := Growth.species(id)
		if not plant.is_empty():
			var stage := Growth.starting_stage(id)
			item.plant = plant
			item.growth_stage = stage
			item.radius = maxf(float(item.radius),float(Growth.PLANTS[plant].width)*.5+.05)
			if Growth.Woody.PROFILES.has(plant): item.radius = maxf(item.radius,Vector2(Growth.PLANTS[plant].width,Growth.PLANTS[plant].depth).length()*.55+.10)
			if id.contains("@"):
				item.name += " · "+Growth.STAGES[stage]
				if stage == 0: item.category = "Seeds"
		return item
	return {}

static func master_record(id: String) -> Dictionary:
	return MasterIndex.shared().by_id(id)

static func stage_id(id: String, stage: int) -> String:
	if id.begins_with("design_"): return id
	var plant := Growth.species(id)
	if plant.is_empty(): return id
	return plant+{0:"@seed",2:"@seedling",3:"@young",4:""}.get(stage,"")

static func icon(item: Dictionary) -> Texture2D:
	if item.has("template"): item = original(item.template)
	if Growth.Woody.PROFILES.has(item.get("plant",item.id)):
		return load("res://assets/garden_art/icons/"+str(item.get("plant",item.id))+"_growing.svg")
	if item.get("plant",item.id) in ["climbing_rose","clematis","honeysuckle","ivy","wisteria"]:
		return load("res://assets/garden_art/icons/"+str(item.get("plant",item.id))+".svg")
	if item.id in preload("res://assets/garden_art/garden_boundary.gd").IDS or preload("res://assets/garden_art/french_collection.gd").SIZES.has(item.id) or preload("res://assets/garden_art/roman_collection.gd").SIZES.has(item.id) or preload("res://assets/garden_art/enchanted_collection.gd").SIZES.has(item.id) or preload("res://assets/garden_art/rustic_collection.gd").SIZES.has(item.id) or preload("res://assets/garden_art/woodland_collection.gd").SIZES.has(item.id):
		return load("res://assets/garden_art/icons/"+str(item.id)+".svg")
	var texture := AtlasTexture.new()
	texture.atlas = ATLAS
	var cell := Vector2(ATLAS.get_size())/4.0
	texture.region = Rect2(Vector2(int(item.icon)%4,int(item.icon)/4)*cell,cell)
	texture.filter_clip = true
	return texture

# Local development economy tuning. Existing decorations/nursery plants stay free.
const SEED_PRICE := 5

static func is_seed(item: Dictionary) -> bool:
	return item.has("plant") and int(item.get("growth_stage",4))==0

static func purchase_cost(item: Dictionary) -> int:
	if item.has("template"): return int(item.price)
	return SEED_PRICE if is_seed(item) else 0

static func requires_stock(item: Dictionary) -> bool:
	return item.has("template") or item.get("id","")=="candle" or is_seed(item)

static func placeable(item: Dictionary) -> bool:
	return not item.is_empty() and item.get("available",true) and float(item.get("radius",0)) > 0
