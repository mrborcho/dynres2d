class_name DynResPerfMonitor
extends Node
## Rolling frame-time statistics. Emits periodically; never touches rendering.

signal stats_updated(fps: float, frame_ms: float)

var ema_ms: float = 16.7

var _accum_time: float = 0.0
var _frames: int = 0
var _emit_accum: float = 0.0


func _process(delta: float) -> void:
	if delta <= 0.0:
		return
	var ms := delta * 1000.0
	ema_ms = lerpf(ema_ms, ms, 0.05)
	_accum_time += delta
	_emit_accum += delta
	_frames += 1
	if _emit_accum >= 0.25:
		var fps := float(_frames) / maxf(_accum_time, 0.001)
		stats_updated.emit(fps, ema_ms)
		_accum_time = 0.0
		_frames = 0
		_emit_accum = 0.0


func get_fps() -> float:
	if ema_ms <= 0.0:
		return 0.0
	return 1000.0 / ema_ms


func get_frame_ms() -> float:
	return ema_ms
