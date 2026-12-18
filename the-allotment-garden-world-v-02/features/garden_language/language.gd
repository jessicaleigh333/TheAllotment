extends RefCounted
## GardenScript v0.2: deterministic, display-only controlled vocabulary.
## No gameplay execution, network calls, or permissions are provided by translation.
const VERSION := "0.2"
const WORDS := {
	"hello": "vela", "goodbye": "resta", "welcome": "aveli", "friend": "mirel",
	"garden": "sylva", "home": "rutha", "seed": "nivi", "plant": "nivor",
	"water": "aurel", "rain": "aura", "sun": "solen", "moon": "lunia",
	"star": "estel", "soil": "toren", "earth": "terrae", "root": "ruth",
	"leaf": "liva", "flower": "fiora", "bloom": "fioren", "tree": "arvon",
	"rose": "rosel", "herb": "verdi", "fruit": "pomel", "bee": "biri",
	"bird": "avon", "butterfly": "paveli", "pond": "narel", "wind": "sira",
	"grow": "velor", "observe": "liven", "harvest": "gathor", "rest": "restor",
	"share": "miren", "help": "alven", "thank": "selin", "you": "tuva",
	"i": "iva", "we": "ivae", "my": "ivam", "your": "tuvam",
	"our": "ivarem", "the": "el", "a": "an", "and": "en",
	"with": "vi", "in": "il", "is": "essa", "are": "essan",
	"good": "bela", "beautiful": "belora", "peace": "seren", "life": "vita",
	"today": "diora", "tomorrow": "dioren", "night": "nocta", "morning": "auren",
	"spring": "verna", "summer": "solara", "autumn": "ambera", "winter": "nivae",
	"new": "neva", "old": "olden", "small": "minel", "large": "grandor",
	"love": "amora", "hope": "espera", "please": "sela", "grower": "velari",
	"nature": "natur", "time": "temora", "patience": "pacera", "together": "unira",
	"truth": "vera",
	"knowledge": "scienta",
	"evidence": "evida",
	"uncertainty": "dubera",
	"variation": "varia",
	"cause": "causa",
	"discovery": "lumer",
	"correction": "emenda",
	"balance": "harmona",
	"continuously": "eternum",
	"complex": "intrava",
	"many": "multa",
	"causes": "causan",
	"possible": "potera",
	"learn": "discela",
	"research": "investara",
	"academic": "academia",
	"realistic": "realora",
	"simulation": "simora",
	"source": "fonta",
	"sources": "fontan",
	"observation": "liventa",
	"unknown": "incerta",
	"confidence": "fidela",
	"improve": "melora",
	"conflicting": "discorda",
	"model": "forma",
	"real": "verala",
	"world": "orbis",
	"accuracy": "exacta",
	"goal": "tenda",
	"from": "deva",
	"vary": "variar"
}
const ALPHABET := "abcdefghijklmnopqrstuvwxyz"
const PUNCT := ".,!?'"
const LIMIT := 240

static func translate(source: String, reverse: bool = false) -> Dictionary:
	if source.length() > LIMIT:
		return {"ok": false, "error": "Use at most 240 characters."}
	var table: Dictionary = WORDS
	if reverse:
		table = {}
		for word in WORDS:
			table[WORDS[word]] = word
	var result := ""
	var unknown: Array[String] = []
	var token := RegEx.new()
	token.compile("[a-zA-Z]+|[^a-zA-Z]")
	for part in token.search_all(source):
		var item: String = part.get_string().to_lower()
		if item.length() > 0 and ALPHABET.contains(item[0]):
			if table.has(item):
				result += table[item]
			elif not unknown.has(item):
				unknown.append(item)
		elif item in [" ", "\n", "\t"] or PUNCT.contains(item):
			result += item
		else:
			if not unknown.has(item):
				unknown.append(item)
	if not unknown.is_empty():
		return {"ok": false, "error": "Unrecognized in this edition: " + ", ".join(unknown)}
	return {"ok": true, "text": result}

## Numeric representation of original glyphs. 00 = space; 01–26 = a–z;
## 27–31 = punctuation. Artwork is derived from five binary leaf positions.
static func rune_codes(source: String) -> Dictionary:
	if source.length() > LIMIT:
		return {"ok": false, "error": "Use at most 240 characters."}
	var codes := PackedInt32Array()
	for letter in source.to_lower():
		var id := ALPHABET.find(letter)
		if id >= 0:
			codes.append(id + 1)
		elif letter in [" ", "\n", "\t"]:
			codes.append(0)
		elif PUNCT.contains(letter):
			codes.append(27 + PUNCT.find(letter))
		else:
			return {"ok": false, "error": "Unsupported rune symbol: " + letter}
	return {"ok": true, "codes": codes}

static func from_codes(source: String) -> Dictionary:
	if source.length() > LIMIT * 4:
		return {"ok": false, "error": "Rune sequence too long."}
	var result := ""
	var parts := source.strip_edges().split(" ", false)
	if parts.size() > LIMIT:
		return {"ok": false, "error": "Rune sequence too long."}
	for part in parts:
		if part.length() != 2 or not part.is_valid_int() or part[0] not in "0123" or part[1] not in "0123456789":
			return {"ok": false, "error": "Rune codes must be two digits (00–31)."}
		var id := part.to_int()
		if id == 0:
			result += " "
		elif id <= 26:
			result += ALPHABET[id - 1]
		elif id <= 31:
			result += PUNCT[id - 27]
		else:
			return {"ok": false, "error": "Unknown rune code: " + part}
	return {"ok": true, "text": result}

static func codes_text(codes: PackedInt32Array) -> String:
	var parts := PackedStringArray()
	for code in codes:
		parts.append("%02d" % code)
	return " ".join(parts)
