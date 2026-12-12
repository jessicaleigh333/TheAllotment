extends VBoxContainer

func _ready() -> void:
	var tabs := HBoxContainer.new()
	add_child(tabs)
	var pages: Array[Control] = []
	for title in ["Louise", "Growing Guide", "Soil & wildlife"]:
		var tab := Button.new()
		tab.text = title
		tabs.add_child(tab)
		var page := VBoxContainer.new()
		add_child(page)
		pages.append(page)
		tab.pressed.connect(_show_page.bind(pages, page))

	_line(pages[0], "Welcome to the garden. Choose your free garden in Your estate, then choose an owned garden in the Market to plant a seed. Plants grow in real time while you are away.")
	_line(pages[0], "Open Backpack → Plants and harvest to water a planting, check harvest readiness or sell what you picked. Your Garden Diary records watering and harvests.")
	_line(pages[0], "If leaves look damaged in a real garden, check both sides for insects, note the pattern of damage and check soil moisture before deciding what caused it.")
	_line(pages[0], "Visit Soil & wildlife for a short observation walk. A rain forecast alone cannot tell you whether a plant needs water.")

	_line(pages[1], "Sweet basil grows in full sun and moist soil that drains well. Check the soil before watering, especially after rain. Watch for new side shoots after pinching and pick leafy tips once the plant is established.")
	_source(pages[1], "University of Maryland Extension · Sweet basil", "https://extension.umd.edu/resource/growing-basil-home-garden")
	_line(pages[1], "Cosmos grows in full sun and moist soil that drains well. Watch for new buds and open flowers. If leaves look damaged, check for aphids on new growth or slugs nearby. Damage alone cannot identify a pest.")
	_source(pages[1], "Royal Horticultural Society · Cosmos", "https://www.rhs.org.uk/plants/30717/cosmos-bipinnatus/details")
	_line(pages[1], "In this garden, established basil and cosmos yield sprigs or stems. The game uses its own picking intervals and quantities. The Diary records your watering and harvests. Use the care notes above for real plants.")

	_line(pages[2], "For a real garden, feel the soil below the surface before watering. Rain may miss sheltered ground, and plants differ in their needs. Compare soil, weather and recent care before deciding; a watering date is not a moisture reading.")
	_source(pages[2], "RHS · Watering", "https://www.rhs.org.uk/garden-jobs/watering")
	_line(pages[2], "Watch which flowers local pollinators visit and when. A range of flowering seasons can offer food over more of the year. Record what you actually see; an insect visiting a flower does not establish that a plant is damaged.")
	_source(pages[2], "RHS · Plants for pollinators", "https://www.rhs.org.uk/wildlife/native-and-non-native-plants-for-pollinators")
	_line(pages[2], "Trees and shrubs can offer food and shelter. Where suitable in a real garden, leaf litter, hollow stems and decaying wood can provide habitat. These are observation ideas; the game's Diary currently records your watering and harvests.")
	_source(pages[2], "RHS · Encourage garden wildlife", "https://www.rhs.org.uk/wildlife/in-the-garden/encourage-wildlife-to-your-garden")
	_show_page(pages, pages[0])

func _show_page(pages: Array[Control], selected: Control) -> void:
	for page in pages:
		page.visible = page == selected

func _line(page: Control, value: String) -> void:
	var label := Label.new()
	label.text = value
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override("font_color", Color("334632"))
	page.add_child(label)

func _source(page: Control, title: String, url: String) -> void:
	var link := LinkButton.new()
	link.text = title
	link.uri = url
	link.add_theme_color_override("font_color", Color("285641"))
	page.add_child(link)
