extends Node3D
const Designs := preload("res://features/market/designs.gd")
const Stack := preload("res://features/market/stack_rules.gd")
## Shared UV-mapped art meshes; size and growth are independent of mesh detail.
@export var item_id := "rose"
@export var growth_age_days := -1.0
@export var blossom_tint := Color.WHITE
const Growth := preload("res://features/market/plant_growth.gd")
const Art := preload("res://assets/garden_art/garden_library.gd")
var draft := {}
var current_stage := 4
var current_growth_state := {}
## Transient inputs from a visual preview or a future shared environment adapter.
## Never merged into botanical growth state or player save records.
var foliage_context := {}

func _ready() -> void:
 rebuild(growth_age_days)

func rebuild(age: float = -1.0) -> void:
 for child in get_children(): child.free()
 for key in ["woody_growth_state","woody_growth_id","design_scale"]:
  if has_meta(key): remove_meta(key)
 current_growth_state = {}
 var recipe: Dictionary = draft if not draft.is_empty() else Designs.active.get(item_id,{})
 var source: String = recipe.get("template",item_id)
 var plant := Growth.species(source)
 var dimensions: Vector3
 if not plant.is_empty():
  if age < 0: age = Growth.starting_age(item_id)
  growth_age_days = age
  var state := Growth.state(plant,age)
  current_stage = state.stage
  current_growth_state = state
  dimensions = Vector3(state.width,state.height,state.get("depth",state.width))
  if Growth.Woody.PROFILES.has(plant):
   set_meta("woody_growth_state",state)
   set_meta("woody_growth_id",plant)
  var render_state := state.duplicate(true)
  for field in ["dormant","leaf_retention"]:
   if foliage_context.has(field): render_state[field] = foliage_context[field]
  Art.attach(self,plant+"@growing" if Growth.Woody.PROFILES.has(plant) else plant,current_stage,blossom_tint,render_state if Growth.Woody.PROFILES.has(plant) else {})
 else:
  Art.attach(self,"open_pot" if source == "planter" else source)
  dimensions = Art.Woodland.SIZES.get(source,Art.Rustic.SIZES.get(source,Art.Enchanted.SIZES.get(source,Art.Roman.SIZES.get(source,Art.French.SIZES.get(source,Art.Boundary.SIZES.get(source,Art.SIZES.get(source,Vector3.ONE)))))))
 if source == "planter": dimensions.y = .43
 if source in ["honey","wick","wax"]: dimensions = Vector3(.08,.1,.08)
 if source == "candle": dimensions = Vector3(.09,.2,.09)
 if not recipe.is_empty():
  if Stack.can_resize(source):
   var factor := Designs.dimensions(recipe)/Stack.original_size(source)
   set_meta("design_scale",factor)
   dimensions *= factor
  Designs.finish(self,recipe)
 if not plant.is_empty(): current_growth_state.height = dimensions.y
 _fit_dimensions(dimensions)
 if source == "fountain" and not get_meta("placement_preview",false):
  var water := preload("res://assets/garden_art/water_effect.gd").new()
  get_node("Geometry").add_child(water)
  water.audio.volume_db = linear_to_db(recipe.get("volume",.14))
 if source in ["lantern","candle"] or Art.Enchanted.SIZES.has(source) or source == "fairy_light_arbor" or Art.Woodland.GLOW.has(source):
  var effect := preload("res://assets/garden_art/enchanted_glow.gd").new()
  effect.name = "EnchantedGlow"
  effect.item_id = source
  effect.position = Art.Woodland.GLOW.get(source,Art.Enchanted.ANCHORS.get(source,Vector3(0,2,.30)))
  if source in ["lantern","candle"]:
   effect.item_id = "lantern"
   effect.intensity = recipe.get("brightness",1.0)
   effect.position = Vector3.UP*dimensions.y*(.9 if source=="candle" else .42)
  add_child(effect)
 if not plant.is_empty() and current_stage == 0:
  var marker := Label3D.new()
  marker.text = (Growth.Woody.PROFILES[plant].name+" · "+str(current_growth_state.name)) if Growth.Woody.PROFILES.has(plant) else plant.capitalize()+" · Seed"
  marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
  marker.pixel_size = .002
  marker.position.y = .18
  add_child(marker)

 if get_meta("art_collision_requested",false): Art.add_collision(self)

func mesh_bounds() -> AABB:
 var bounds := AABB()
 var first := true
 for mesh in find_children("*","MeshInstance3D",true,false):
  var local: AABB = (global_transform.affine_inverse()*mesh.global_transform)*mesh.get_aabb()
  bounds = local if first else bounds.merge(local)
  first = false
 return bounds

func _fit_dimensions(target: Vector3) -> void:
 var bounds := mesh_bounds()
 if minf(bounds.size.x,minf(bounds.size.y,bounds.size.z)) <= 0: return
 var geometry := Node3D.new()
 geometry.name = "Geometry"
 var children := get_children()
 add_child(geometry)
 for child in children:
  if child is Node3D: child.reparent(geometry,true)
 geometry.scale = target/bounds.size
 geometry.position.y = -bounds.position.y*geometry.scale.y
