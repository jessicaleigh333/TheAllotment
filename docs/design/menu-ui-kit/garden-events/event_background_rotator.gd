extends Control
## Optional reusable background-only component for a parent Garden Events screen.
## Put behind real event UI. Does not change time, event data, or saves.
@export var backgrounds: Array[Texture2D] = []
@export_range(2.0, 120.0, 1.0) var hold_seconds: float = 25.0
@export_range(0.0, 5.0, 0.1) var fade_seconds: float = 1.2
@export var shuffle: bool = true
@export var rotate_enabled: bool = true
@export var reduced_motion: bool = false

var _pool: Array[Texture2D] = []
var _order: Array[int] = []
var _current_index: int = -1
var _front: TextureRect
var _back: TextureRect
var _timer: Timer
var _transition: Tween

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	_back = _make_layer()
	_front = _make_layer()
	_timer = Timer.new()
	_timer.one_shot = true
	add_child(_timer)
	_timer.timeout.connect(advance)
	visibility_changed.connect(_sync_visibility)
	set_collection(backgrounds)

func _make_layer() -> TextureRect:
	var layer := TextureRect.new()
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	layer.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(layer)
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return layer

func set_collection(textures: Array[Texture2D]) -> void:
	backgrounds = textures.duplicate()
	_pool.clear()
	for texture in backgrounds:
		if texture != null and not _pool.has(texture):
			_pool.append(texture)
	_order.clear()
	_current_index = -1
	if not is_node_ready():
		return
	_stop_transition()
	_front.texture = null
	_back.texture = null
	_front.modulate.a = 1.0
	_back.modulate.a = 1.0
	if not _pool.is_empty():
		_current_index = _next_index()
		_front.texture = _pool[_current_index]
	_sync_visibility()

func _next_index() -> int:
	if _order.is_empty():
		for i in _pool.size():
			_order.append(i)
		if shuffle:
			_order.shuffle()
		# No immediate duplicate across shuffle-cycle boundaries.
		if _order.size() > 1 and _order[0] == _current_index:
			var first := _order.pop_front() as int
			_order.push_back(first)
	return _order.pop_front() as int

func advance() -> void:
	if not is_node_ready() or _pool.size() < 2 or not is_visible_in_tree():
		return
	if _transition != null and _transition.is_running():
		return
	_back.texture = _front.texture
	_back.modulate.a = 1.0
	_current_index = _next_index()
	_front.texture = _pool[_current_index]
	if reduced_motion or fade_seconds <= 0.0:
		_front.modulate.a = 1.0
		_back.texture = null
		_schedule()
		return
	_front.modulate.a = 0.0
	_transition = create_tween()
	_transition.tween_property(_front, "modulate:a", 1.0, fade_seconds)
	_transition.finished.connect(func() -> void:
		_back.texture = null
		_transition = null
		_schedule()
	)

func _stop_transition() -> void:
	if _transition != null:
		_transition.kill()
		_transition = null

func set_rotation_enabled(enabled: bool) -> void:
	rotate_enabled = enabled
	if is_node_ready():
		_sync_visibility()

func set_reduced_motion(enabled: bool) -> void:
	reduced_motion = enabled
	if is_node_ready():
		_stop_transition()
		_front.modulate.a = 1.0
		_back.texture = null
		_sync_visibility()

func _sync_visibility() -> void:
	if not is_node_ready():
		return
	if not is_visible_in_tree():
		_timer.stop()
		_stop_transition()
		_front.modulate.a = 1.0
		_back.texture = null
		return
	_schedule()

func _schedule() -> void:
	_timer.stop()
	if is_visible_in_tree() and rotate_enabled and _pool.size() > 1:
		_timer.start(maxf(hold_seconds, 2.0))
