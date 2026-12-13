class_name DynResGovernor
extends Node
## Owns the current render scale. The host can suspend it (e.g. during its
## own benchmark/calibration) or override it manually; the DynamicResolution
## module only feeds it while auto mode is on. Nothing else in the plugin
## may set the render scale directly.

signal scale_changed(scale: float)

var current_scale: float = 1.0
var min_scale: float = 0.5
var max_scale: float = 1.0
var target_fps: float = 60.0
var auto_enabled: bool = true
var suspended: bool = false
var manual_override: bool = false

var _monitor: DynResPerfMonitor
var _cooldown: float = 0.0


func setup(monitor: DynResPerfMonitor, cfg: DynResConfig) -> void:
	_monitor = monitor
	min_scale = cfg.min_scale
	max_scale = cfg.max_scale
	target_fps = cfg.target_fps
	current_scale = clampf(cfg.initial_scale, min_scale, max_scale)


func _process(delta: float) -> void:
	_cooldown = maxf(0.0, _cooldown - delta)
	if not auto_enabled or suspended or manual_override or _monitor == null:
		return
	if _cooldown > 0.0:
		return
	var target_ms := 1000.0 / maxf(target_fps, 1.0)
	var ema := _monitor.get_frame_ms()
	if ema > target_ms * 1.10 and current_scale > min_scale:
		set_scale(current_scale - 0.05)
		_cooldown = 0.75
	elif ema < target_ms * 0.80 and current_scale < max_scale:
		set_scale(current_scale + 0.05)
		_cooldown = 0.75


func set_scale(value: float) -> void:
	value = clampf(value, min_scale, max_scale)
	if is_equal_approx(value, current_scale):
		return
	current_scale = value
	scale_changed.emit(value)


func set_manual_scale(value: float) -> void:
	manual_override = true
	set_scale(value)


func clear_manual_override() -> void:
	manual_override = false
	_cooldown = 0.75
