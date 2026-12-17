extends RefCounted
## Issue #61 comment 7793542596; untested visual-only admission helper.
# One instance per garden controller; main thread only.
var _last_frame: int = -1
var _last_granted: int = 0

# reserve_calls(frame_id, calls) -> bool; same shared budget as all water queries.
# Each granted token owns one worst-case reservation for THIS frame only.
func select(frame_id: int, floating_tokens: Array, reserve_calls: Callable,
        cost_per_proposal: int = 19) -> Array[int]:
    var granted: Array[int] = []
    if frame_id < 0 or frame_id <= _last_frame:
        return granted
    if not reserve_calls.is_valid() or cost_per_proposal <= 0 or cost_per_proposal > 65536:
        return granted
    if floating_tokens.size() > 4096:
        return granted
    var seen: Dictionary = {}
    var ordered: Array[int] = []
    for token in floating_tokens:
        if not token is int or token <= 0:
            return granted
        if not seen.has(token):
            seen[token] = true
            ordered.append(token)
    _last_frame = frame_id
    if ordered.is_empty():
        return granted
    ordered.sort()
    var start: int = 0
    while start < ordered.size() and ordered[start] <= _last_granted:
        start += 1
    for offset in range(ordered.size()):
        var token: int = ordered[(start + offset) % ordered.size()]
        if reserve_calls.call(frame_id, cost_per_proposal) != true:
            break
        granted.append(token)
        _last_granted = token
    return granted
