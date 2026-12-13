extends VBoxContainer
const Store := preload("res://features/market/market_store.gd")
const Catalog := Store.Catalog
const Designs := Store.Designs
var screen
var editing := ""
var draft := {}
var inputs: VBoxContainer
var form := VBoxContainer.new()
var choices := {}
var expected_revision := ""

func open(owner_screen, id: String) -> void:
	screen = owner_screen
	editing = id
	expected_revision = Catalog.Authoring.revision(screen.store.official_snapshot.get(id,{}))
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation",9)
	add_child(screen._text("Create New Item" if id.is_empty() else "Edit Item",23))
	var limitation := Catalog.Authoring.availability()
	add_child(screen._text(limitation if not limitation.is_empty() else "Saves to the official catalog · available to every profile",14))
	choices.merge(Catalog.SUPPLIES)
	choices["candle"] = "Pillar candle"
	for item in Catalog.ITEMS: choices[item.id] = item.name
	for key in Designs.active: choices[key] = Catalog.by_id(key).name
	if id.is_empty():
		var templates := {"candle":"Pillar candle"}
		for key in choices:
			if not key.begins_with("design_"): templates[key] = choices[key]
		var models := picker(templates)
		models.item_selected.connect(func(i): load_template(models.get_item_metadata(i)))
		add_child(models)
	add_child(form)
	load_template("candle" if id.is_empty() else id)

func picker(items: Dictionary) -> OptionButton:
	var options := OptionButton.new()
	options.fit_to_longest_item = false
	options.clip_text = true
	for id in items:
		options.add_item(items[id])
		options.set_item_metadata(options.item_count-1,id)
	return options

func row(title: String, control: Control) -> void:
	var line := HBoxContainer.new()
	var caption: Label = screen._text(title,15)
	caption.custom_minimum_size.x = 128
	line.add_child(caption)
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(control)
	form.add_child(line)

func number(key: String,title: String,low: float,high: float,step: float) -> void:
	var field := SpinBox.new()
	field.min_value = low
	field.max_value = high
	field.step = step
	field.value = draft[key]
	field.set_meta("recipe_field",key)
	field.value_changed.connect(func(value):
		draft[key] = value
		if key!="price": preview())
	row(title,field)

func load_template(id: String) -> void:
	screen._clear(form)
	var item := Catalog.by_id(id)
	var size_m := Store.Stack.size(id)
	draft = {"version":1,"template":Designs.source(id),"name":item.name,"category":item.category,
		"description":item.description,"price":item.get("price",0) if item.has("template") else 0,"flavor":"","width":size_m.x,"height":size_m.y,
		"depth":size_m.z,"material":"Original","color":"ffffff","brightness":1,"volume":.14,"ingredients":item.get("ingredients",{}).duplicate(true)}
	draft.merge(Designs.active.get(id,{}).duplicate(true),true)
	var resize := Store.Stack.can_resize(draft.template)
	if not resize:
		var fixed := Store.Stack.original_size(draft.template)
		draft.merge({"width":fixed.x,"height":fixed.y,"depth":fixed.z},true)
	for key in ["name","description","flavor","category"]:
		var field := LineEdit.new()
		field.max_length = 1024
		field.text = draft[key]
		field.text_changed.connect(func(value): draft[key] = value)
		row("Flavor text" if key=="flavor" else key.capitalize(),field)
	number("price","Price · Runes",0,10000000,1)
	if resize:
		for key in ["width","height","depth"]: number(key,key.capitalize()+" · m",.01,50,.001)
	else:
		form.add_child(screen._text("Plant size follows its species and real-time growth." if not Store.Growth.species(draft.template).is_empty() else "This wearable fits the avatar; object resizing is unavailable.",14))
	var color := ColorPickerButton.new()
	color.edit_alpha = false
	color.color = Color(draft.color)
	color.color_changed.connect(func(value): draft.color = value.to_html(false); preview())
	row("Color",color)
	var material := OptionButton.new()
	for finish in Designs.FINISHES: material.add_item(finish)
	material.select(Designs.FINISHES.find(draft.material))
	material.item_selected.connect(func(i): draft.material = Designs.FINISHES[i]; preview())
	row("Material",material)
	if draft.template in ["candle","lantern"]: number("brightness","Light strength",0,4,.05)
	if draft.template=="fountain": number("volume","Water volume",0,1,.01)
	form.add_child(screen._text("Crafting ingredients · makes one",17))
	inputs = VBoxContainer.new()
	form.add_child(inputs)
	refresh_inputs()
	var line := HBoxContainer.new()
	var options := picker(choices)
	options.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(options)
	var amount := SpinBox.new()
	amount.min_value = 1
	amount.max_value = 999
	line.add_child(amount)
	line.add_child(screen._button("Set",func():
		var key = options.get_item_metadata(options.selected)
		if key == editing:
			screen.status.text = "An item cannot be its own ingredient."
			return
		draft.ingredients[key] = int(amount.value)
		refresh_inputs()))
	form.add_child(line)
	preview()

func refresh_inputs() -> void:
	screen._clear(inputs)
	for id in draft.ingredients:
		inputs.add_child(screen._button("Remove · %s ×%d" % [Catalog.by_id(id).name,draft.ingredients[id]],func():
			draft.ingredients.erase(id)
			refresh_inputs()))

func preview() -> void:
	screen._clear(screen.details)
	screen.details.add_child(screen._text("Live preview",20,Color("334632")))
	screen.details.add_child(screen._text("Dimensions in metres",14,Color("334632")))
	screen._preview(draft.template,draft)
	if not editing.is_empty():
		screen.details.add_child(screen._button("Save Changes",save.bind(false),true))
	screen.details.add_child(screen._button("Save as New Item",save.bind(true),true))
	screen.details.add_child(screen._button("Cancel",screen.refresh))

func save(as_new: bool) -> void:
	var latest := Store.new()
	var id := latest.save_design(draft,"" if as_new else editing, "" if as_new else expected_revision)
	if id.is_empty():
		screen.status.text = latest.last_error
		return
	screen.store = latest
	screen.selected = id
	if screen.world!=null: screen.world.market_garden.reload_items()
	screen.refresh()
	screen.status.text = "Saved to official catalog · "+draft.name+" · "+id if latest.last_error.is_empty() else latest.last_error
