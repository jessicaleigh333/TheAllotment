extends RefCounted
## Effective official recipes plus preserved legacy profile designs. Geometry uses shipped templates.
static var active := {}
const FINISHES := ["Original","Matte","Glazed","Brass","Iron","Wax"]

static func source(id: String) -> String:
	return active.get(id,{}).get("template",id)

static func dimensions(recipe: Dictionary) -> Vector3:
	return Vector3(recipe.width,recipe.height,recipe.depth)

static func valid(id: String, recipe: Variant, sources: Dictionary) -> bool:
	if not recipe is Dictionary or recipe.get("version") != 1: return false
	for key in ["name","category","description","flavor","template","color","material"]:
		if not recipe.get(key) is String or recipe[key].length()>1024: return false
	if recipe.name.strip_edges().is_empty() or recipe.category.strip_edges().is_empty(): return false
	if not sources.has(recipe.template) or recipe.material not in FINISHES or not Color.html_is_valid(recipe.color): return false
	if id != recipe.template and not (id.begins_with("design_") and id.length()==31 and id.substr(7).is_valid_hex_number()): return false
	for key in ["width","height","depth","price","brightness","volume"]:
		var number = recipe.get(key)
		if not (number is float or number is int) or not is_finite(number): return false
		if key in ["width","height","depth"] and (number<.01 or number>50): return false
	if recipe.price<0 or recipe.price>10000000 or recipe.price!=floor(recipe.price): return false
	if recipe.brightness<0 or recipe.brightness>4 or recipe.volume<0 or recipe.volume>1: return false
	if not recipe.get("ingredients") is Dictionary: return false
	for input in recipe.ingredients:
		if input==id or not sources.has(input): return false
		var amount = recipe.ingredients[input]
		if not (amount is float or amount is int) or amount<1 or amount>999 or amount!=floor(amount): return false
	return true

static func finish(root: Node3D, recipe: Dictionary) -> void:
	if recipe.material=="Original" and Color(recipe.color)==Color.WHITE: return
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(recipe.color)
	material.vertex_color_use_as_albedo = recipe.material=="Original"
	material.roughness = {"Matte":.93,"Glazed":.14,"Wax":.47}.get(recipe.material,.33)
	if recipe.material in ["Iron","Brass"]:
		material.metallic = .85
		material.albedo_color *= Color("c99d51" if recipe.material=="Brass" else "646974")
	for mesh in root.find_children("*","MeshInstance3D",true,false):
		mesh.mesh = mesh.mesh.duplicate()
		for i in mesh.mesh.get_surface_count():
			var old: Material = mesh.mesh.surface_get_material(i)
			if old is ShaderMaterial and old.get_shader_parameter("kind") in [8,9,13,14]: continue
			if old is StandardMaterial3D and old.transparency!=0: continue
			mesh.mesh.surface_set_material(i,material)
