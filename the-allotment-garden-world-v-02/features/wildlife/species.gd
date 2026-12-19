extends RefCounted
## Version 1. Modern British pilot. Unknown historical abundance stays null.
## All flight/render budgets, geometric fit tests and hours are playtest settings.
const STARLING := {
	"id":"sturnus_vulgaris", "scientific_name":"Sturnus vulgaris", "name":"Common starling",
	"region":"Britain", "historical_abundance":null, "roost_months":[11,12,1,2],
	"minutes":26, "neighbours":7, "group_budget":240, "group_detail":36, "day_budget":19,
	"sources":["https://pubmed.ncbi.nlm.nih.gov/18227508/","https://pubmed.ncbi.nlm.nih.gov/28628640/",
		"https://web-cdn.rspb.org.uk/whats-happening/news/starlings-murmurations"]
}
const MALLARD := {
	"id":"anas_platyrhynchos", "scientific_name":"Anas platyrhynchos", "name":"Mallard",
	"region":"Britain", "historical_abundance":null, "required_depth_m":null,
	"swim_radii":[2.8,1.8], "habitat":"open water",
	"sources":["https://www.wildlifetrusts.org/wildlife-explorer/birds/waterfowl/mallard"]
}
const OWL := {
	"id":"tyto_alba", "scientific_name":"Tyto alba", "name":"Barn owl",
	"region":"Britain", "historical_abundance":null, "hunting_height":12.,
	"sources":["https://www.wildlifetrusts.org/wildlife-explorer/birds/birds-prey/barn-owl"]
}
