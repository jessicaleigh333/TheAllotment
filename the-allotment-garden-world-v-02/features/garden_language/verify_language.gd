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
	var research_phrase := "nature is complex. many causes are possible. we observe, learn and share evidence. we welcome correction."
	var research_expected := "natur essa intrava. multa causan essan potera. ivae liven, discela en miren evida. ivae aveli emenda."
	var research_translation := L.translate(research_phrase)
	if not research_translation.ok or research_translation.get("text") != research_expected:
		failed = true
		printerr("Research vocabulary translation failed")
	else:
		var research_runes := L.rune_codes(research_expected)
		var research_back := L.from_codes(L.codes_text(research_runes.codes))
		if not research_back.ok or L.translate(research_back.text, true).get("text") != research_phrase:
			failed = true
			printerr("Research phrase round trip failed")
	if L.WORDS.size() != 105:
		failed = true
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
