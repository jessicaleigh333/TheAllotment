extends SceneTree
const L = preload("language.gd")
func _initialize() -> void:
	var failed := false
	var seen := {}
	for word in L.WORDS:
		var invented: String = L.WORDS[word]
		if seen.has(invented) or L.translate(word).get("text") != invented or L.translate(invented, true).get("text") != word:
			failed = true
			printerr("Lexicon failure: ", word)
		seen[invented] = true
	var phrase := "hello friend. our garden is beautiful!"
	var encoded := L.translate(phrase)
	var runes := L.rune_codes(encoded.text)
	var back := L.from_codes(L.codes_text(runes.codes))
	if back.text != encoded.text or L.translate(back.text, true).text != phrase:
		failed = true
		printerr("Phrase round trip failed")
	for bad in ["32", "-1", "1", "zz", "01 99"]:
		if L.from_codes(bad).ok:
			failed = true
	if L.translate("invented unknown").ok or L.translate("a".repeat(241)).ok or L.rune_codes("🌱").ok:
		failed = true
	var all := L.ALPHABET + " " + L.PUNCT
	if L.from_codes(L.codes_text(L.rune_codes(all).codes)).text != all:
		failed = true
	print("GardenScript vocabulary: ", L.WORDS.size(), "; all symbols and phrase roundtrip; invalid input checks; ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)
