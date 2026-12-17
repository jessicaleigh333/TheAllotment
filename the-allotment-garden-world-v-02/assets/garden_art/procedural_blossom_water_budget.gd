extends RefCounted
## Shared visual-only water query budget; issue #61 comment 7792286505.
## Main-thread helper. Reserve before any provider call. Not runtime-wired.

var _remaining: int = 0
var _frame: int = -1

func begin_frame(frame_id: int, limit: int = 256) -> bool:
    if frame_id < 0 or limit < 0 or limit > 65536:
        return false
    if frame_id <= _frame:
        return false
    _frame = frame_id
    _remaining = limit
    return true

func remaining() -> int:
    return _remaining

# Conservative reservation; unused calls are not refunded.
func reserve(frame_id: int, calls: int) -> bool:
    if _frame < 0 or frame_id != _frame or calls <= 0:
        return false
    if calls > _remaining:
        return false
    _remaining -= calls
    return true
