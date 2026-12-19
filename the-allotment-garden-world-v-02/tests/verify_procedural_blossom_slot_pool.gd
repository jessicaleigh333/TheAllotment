extends SceneTree
## Proposed executable fixture for issue #61; not yet run.
const Pool := preload("res://assets/garden_art/procedural_blossom_slot_pool.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("verify")

func check(label: String, condition: bool) -> void:
	if not condition:
		failures += 1
		push_error(label)

func verify() -> void:
	var pool := Pool.new(2)
	var a: int = pool.acquire()
	var b: int = pool.acquire()
	var a_slot: int = pool.slot_for(a)
	check("distinct slots", a > 0 and b > 0 and a_slot >= 0 and pool.slot_for(b) != a_slot)
	check("saturation", pool.acquire() == 0 and pool.active_count() == 2)
	check("release A", pool.release(a))
	var c: int = pool.acquire()
	check("reuse slot, not token", c != a and c > 0 and pool.slot_for(c) == a_slot)
	check("stale token", pool.slot_for(a) == -1 and not pool.release(a))
	check("replacement still active", pool.slot_for(c) == a_slot and pool.active_count() == 2)
	check("release B", pool.release(b))
	check("double release denied", not pool.release(b))
	var d: int = pool.acquire()
	check("only one free slot", d > 0 and pool.acquire() == 0)
	var snapshot: Array = pool.live_tokens()
	for token in snapshot:
		check("snapshot release", pool.release(int(token)))
	check("all released", pool.active_count() == 0)
	var e: int = pool.acquire()
	var f: int = pool.acquire()
	check("slots unique after reuse", pool.slot_for(e) != pool.slot_for(f) and pool.active_count() == 2)
	pool.clear()
	check("clear count", pool.active_count() == 0)
	var g: int = pool.acquire()
	check("clear invalidates old leases", g > f and not pool.release(e) and not pool.release(f))
	check("new lease remains active", pool.slot_for(g) >= 0)
	check("zero capacity", Pool.new(0).acquire() == 0)
	check("negative capacity", Pool.new(-8).acquire() == 0)
	var capped := Pool.new(99999)
	var seen: Dictionary = {}
	for i in range(Pool.MAX_CAPACITY):
		var token: int = capped.acquire()
		var slot: int = capped.slot_for(token)
		check("valid unique capped slot", token > 0 and slot >= 0 and not seen.has(slot))
		seen[slot] = true
	check("hard capacity limit", capped.acquire() == 0 and seen.size() == Pool.MAX_CAPACITY)
	# Test-only injection; production never manipulates internal counters.
	var last := Pool.new(2)
	last._next_token = Pool.MAX_TOKEN - 1
	var penultimate: int = last.acquire()
	var final_token: int = last.acquire()
	check("last tokens unique", penultimate == Pool.MAX_TOKEN - 1 and final_token == Pool.MAX_TOKEN)
	check("release final token", last.release(final_token))
	check("counter cannot wrap", last.acquire() == 0)
	last.clear()
	check("clear cannot wrap counter", last.acquire() == 0)
	if failures == 0:
		print("Blossom slot pool candidate checks passed")
	quit(0 if failures == 0 else 1)
