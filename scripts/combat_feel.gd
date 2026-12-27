extends Node
## Owns Engine.time_scale: brief freezes on heavy hits and slow motion on a perfect dodge.

const HIT_STOP_SCALE := 0.05
const MIN_HIT_STOP_GAP := 0.22
const SLOW_MOTION_SCALE := 0.35

var _hit_stop_left := 0.0
var _hit_stop_gap := 0.0
var _slow_motion_left := 0.0
# The current delta was scaled by this value, even if a hit changed Engine.time_scale since.
var _frame_scale := 1.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func hit_stop(seconds: float) -> void:
	var scaled := seconds * GameState.combat_intensity
	if scaled <= 0.0 or _hit_stop_gap > 0.0:
		return
	_hit_stop_left = scaled
	_hit_stop_gap = scaled + MIN_HIT_STOP_GAP
	_apply()


func slow_motion(seconds: float) -> void:
	_slow_motion_left = maxf(_slow_motion_left, seconds)
	_apply()


func _process(delta: float) -> void:
	var real_delta := delta / _frame_scale
	_hit_stop_left = maxf(0.0, _hit_stop_left - real_delta)
	_hit_stop_gap = maxf(0.0, _hit_stop_gap - real_delta)
	_slow_motion_left = maxf(0.0, _slow_motion_left - real_delta)
	if GameState.phase != GameState.Phase.PLAYING:
		_hit_stop_left = 0.0
		_slow_motion_left = 0.0
	_apply()
	_frame_scale = Engine.time_scale


func _apply() -> void:
	if _hit_stop_left > 0.0:
		Engine.time_scale = HIT_STOP_SCALE
	elif _slow_motion_left > 0.0:
		Engine.time_scale = SLOW_MOTION_SCALE
	else:
		Engine.time_scale = 1.0
