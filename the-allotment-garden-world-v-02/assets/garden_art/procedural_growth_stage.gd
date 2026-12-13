class_name ProceduralGrowthStage
extends RefCounted
## Pure appearance resolver. Dimensions are already resolved by the species growth profile.
## Curve settings are artistic defaults, not verified botanical growth coefficients.
const VERSION := 1
const MAX_BRANCH_COUNT := 1024

static func resolve(
	maturity: float,
	height_m: float,
	spread_m: float,
	mature_branch_count: int,
	deciduous: bool,
	dormant: bool,
	settings: Dictionary = {}
) -> Dictionary:
	for value in [maturity,height_m,spread_m]:
		if not is_finite(value): return {}
	if mature_branch_count>MAX_BRANCH_COUNT: return {}
	var exponent = settings.get("branch_exponent",1.5)
	var foliage_start = settings.get("foliage_start",0.0)
	var foliage_full = settings.get("foliage_full",0.4)
	var retention = settings.get("leaf_retention",1.0)
	for value in [exponent,foliage_start,foliage_full,retention]:
		if not (value is float or value is int) or not is_finite(float(value)): return {}
	if exponent<=0 or foliage_start<0 or foliage_full>1 or foliage_full<=foliage_start: return {}
	var progress := clampf(maturity,0.0,1.0)
	var foliage := smoothstep(float(foliage_start),float(foliage_full),progress)*clampf(float(retention),0.0,1.0)
	if deciduous and dormant: foliage = 0.0
	return {
		"height_m":maxf(0.0,height_m),
		"spread_m":maxf(0.0,spread_m),
		"branch_count":roundi(maxi(0,mature_branch_count)*pow(progress,float(exponent))),
		"foliage_fraction":foliage,
		"dormant":dormant
	}
