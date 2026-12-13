class_name ProceduralOrganVisibility
extends RefCounted
## Explicit organ-phase input for grouped models. Age labels are not phenology.
const ORGANS := ["Stems","Leaves","Flowers","Fruit"]
const PHASES := ["seed","vegetative","flowering","fruiting"]

static func apply(plant: Node3D, stage: String, deciduous: bool, dormant: bool, options: Dictionary = {}) -> PackedStringArray:
	if not is_instance_valid(plant): return PackedStringArray(["Missing plant"])
	var phase := stage.strip_edges().to_lower()
	if phase not in PHASES: return PackedStringArray(["Unknown organ phase; visibility unchanged"])
	var overrides = options.get("visibility",{})
	var bindings = options.get("bindings",{})
	if not overrides is Dictionary or not bindings is Dictionary: return PackedStringArray(["Invalid organ options"])
	for organ in overrides:
		if organ not in ORGANS or not overrides[organ] is bool: return PackedStringArray(["Invalid organ visibility override"])
	for organ in bindings:
		if organ not in ORGANS: return PackedStringArray(["Unknown organ binding"])
	var visibility := {"Stems":phase!="seed","Leaves":phase!="seed" and not (deciduous and dormant),"Flowers":phase=="flowering" and not dormant,"Fruit":phase=="fruiting"}
	# Explicit per-organ state supports simultaneous flowers/fruit and persistent fruit.
	# Dormancy alone does not imply fruit loss. The supplied phase is a rendering input.
	visibility.merge(overrides,true)
	var targets := {}
	var errors := PackedStringArray()
	for organ in ORGANS:
		var binding = bindings.get(organ,NodePath(organ))
		if not (binding is String or binding is NodePath):
			errors.append("Invalid path for "+organ)
			continue
		var path := NodePath(binding)
		if path.is_absolute() or path.get_subname_count()>0 or ".." in String(path).split("/") or path.is_empty():
			errors.append("Organ path must stay within plant: "+organ)
			continue
		var node := plant.get_node_or_null(path) as Node3D
		if node==null:
			if bindings.has(organ): errors.append("Missing organ node: "+organ)
			continue
		if node==plant or not plant.is_ancestor_of(node):
			errors.append("Organ target must be a plant descendant: "+organ)
			continue
		if targets.values().has(node):
			errors.append("One node cannot represent multiple independently visible organs")
			continue
		targets[organ] = node
	# Validate the whole request before changing any node.
	if not errors.is_empty(): return errors
	for organ in targets: targets[organ].visible = visibility[organ]
	return errors
