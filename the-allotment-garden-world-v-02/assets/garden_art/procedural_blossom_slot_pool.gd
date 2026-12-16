extends RefCounted
# Fixed logical slots; render storage is deliberately separate.
const MAX_CAPACITY := 4096
const MAX_TOKEN: int = 9223372036854775807
var _free: Array[int] = []
var _owners: Dictionary = {} # lease token -> slot
var _next_token: int = 1
var _exhausted := false
var _capacity := 0

func _init(capacity: int = 256) -> void:
    _capacity = clampi(capacity, 0, MAX_CAPACITY)
    for slot in range(_capacity - 1, -1, -1):
        _free.append(slot)

# Zero means denied. Do not queue denied emissions for later.
func acquire() -> int:
    if _free.is_empty() or _exhausted:
        return 0
    var token := _next_token
    if token == MAX_TOKEN:
        _exhausted = true
    else:
        _next_token += 1
    var slot: int = _free.pop_back()
    _owners[token] = slot
    return token

func slot_for(token: int) -> int:
    return int(_owners.get(token, -1))

# Caller must hide the live render instance BEFORE releasing the lease.
# Stale callers must check slot_for(token) before touching any slot.
func release(token: int) -> bool:
    var slot := slot_for(token)
    if slot < 0:
        return false
    _owners.erase(token)
    _free.append(slot)
    return true

func active_count() -> int:
    return _owners.size()

# Snapshot permits release while iterating; order is NOT a visual random seed.
func live_tokens() -> Array:
    return _owners.keys()

# Call only AFTER hiding every active render instance and clearing state.
# Keep token counter monotonic so late callbacks cannot alias new leases.
func clear() -> void:
    _owners.clear()
    _free.clear()
    for slot in range(_capacity - 1, -1, -1):
        _free.append(slot)
