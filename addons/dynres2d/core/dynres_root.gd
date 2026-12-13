class_name DynResRoot
extends Node
## Entry point of the DynRes2D prototype. Add one DynResRoot to your scene;
## it builds the enabled modules, owns every global-state change through
## the governor/provider, and restores the original scale/MSAA when the
## plugin is disabled or leaves the tree. Nothing here runs unless the
## host adds this node.

signal scale_changed(scale: float)
signal module_toggled(module_name: String, enabled: bool)
signal stats_updated(fps: float, frame_ms: float, scale: float)

@export var config: DynResConfig

var governor: DynResGovernor
var monitor: DynResPerfMonitor
var provider: Node  # DynResWindowScaleProvider | DynResHostCallbackProvider
var modules: Dictionary = {}

var _want_upscaler: bool = true
var _want_telemetry: bool = true


func _ready() -> void:
	if config == null:
		config = DynResConfig.new()
	_build_provider()
	monitor = DynResPerfMonitor.new()
	add_child(monitor)
	monitor.stats_updated.connect(_on_stats)
	governor = DynResGovernor.new()
	governor.setup(monitor, config)
	add_child(governor)
	governor.scale_changed.connect(_on_scale_changed)
	_build_modules()
	if config.dynres_enabled:
		_apply_scale(governor.current_scale)
	else:
		governor.suspended = true
		_set_upscaler_visual(false)
		_set_telemetry_visual(false)


func _exit_tree() -> void:
	if provider != null and provider.has_method("restore"):
		provider.restore()
	var msaa := modules.get("msaa_governor") as DynResMsaaGovernor
	if msaa != null:
		msaa.restore()


func _build_provider() -> void:
	match config.provider:
		DynResConfig.Provider.HOST_CALLBACK:
			provider = DynResHostCallbackProvider.new()
		DynResConfig.Provider.SUBVIEWPORT:
			provider = DynResSubViewportProvider.new()
		_:
			provider = DynResWindowScaleProvider.new()
	add_child(provider)


func _build_modules() -> void:
	var dynamic_module := DynResDynamicResolution.new()
	dynamic_module.configure(governor)
	add_child(dynamic_module)
	modules["dynamic_resolution"] = dynamic_module
	dynamic_module.set_enabled(config.dynamic_resolution_enabled)

	var upscaler := DynResSpatialUpscaler.new()
	add_child(upscaler)
	upscaler.configure(config, provider)
	modules["upscaler"] = upscaler
	_want_upscaler = config.upscaler_enabled

	var msaa := DynResMsaaGovernor.new()
	add_child(msaa)
	modules["msaa_governor"] = msaa
	var world_vp := get_world_viewport()
	if world_vp != null:
		msaa.set_target_viewport(world_vp)
	msaa.set_enabled(config.msaa_governor_enabled)

	var gates := DynResPostFxGates.new()
	add_child(gates)
	modules["post_fx_gates"] = gates
	gates.set_enabled(config.post_fx_gates_enabled)

	var hud := DynResHudProtection.new()
	add_child(hud)
	modules["hud_protection"] = hud
	hud.set_enabled(config.hud_protection_enabled)

	var temporal := DynResTemporalStatic.new()
	add_child(temporal)
	modules["temporal_static"] = temporal
	temporal.set_enabled(config.temporal_enabled)

	var telemetry := DynResTelemetryOverlay.new()
	add_child(telemetry)
	modules["telemetry"] = telemetry
	_want_telemetry = config.telemetry_enabled
	telemetry.set_enabled(config.telemetry_enabled)


func _apply_scale(scale: float) -> void:
	if provider != null and provider.has_method("apply_scale"):
		provider.apply_scale(scale)
	var upscaler := modules.get("upscaler") as DynResSpatialUpscaler
	if upscaler != null:
		upscaler.set_source_scale(scale)
	var msaa := modules.get("msaa_governor") as DynResMsaaGovernor
	if msaa != null:
		msaa.apply_scale(scale)
	var gates := modules.get("post_fx_gates") as DynResPostFxGates
	if gates != null:
		gates.apply_scale(scale)


func _on_scale_changed(scale: float) -> void:
	if config != null and config.dynres_enabled:
		_apply_scale(scale)
	scale_changed.emit(scale)
	_update_telemetry(0.0, 0.0)


func _on_stats(fps: float, frame_ms: float) -> void:
	stats_updated.emit(fps, frame_ms, governor.current_scale if governor != null else 1.0)
	_update_telemetry(fps, frame_ms)


func _update_telemetry(fps: float, frame_ms: float) -> void:
	var telemetry := modules.get("telemetry") as DynResTelemetryOverlay
	if telemetry == null or governor == null:
		return
	var state := "auto"
	if governor.manual_override:
		state = "manual"
	elif governor.suspended or not governor.auto_enabled:
		state = "suspendido"
	var up_on: bool = false
	var up := modules.get("upscaler") as DynResSpatialUpscaler
	if up != null:
		up_on = up.is_enabled
	telemetry.set_stats(fps, frame_ms, governor.current_scale, PackedStringArray([
		"modo: " + state,
		"upscaler: " + ("on" if up_on else "off"),
	]))


func _set_upscaler_visual(on: bool) -> void:
	var up := modules.get("upscaler") as DynResSpatialUpscaler
	if up != null:
		up.set_enabled(on)


func _set_telemetry_visual(on: bool) -> void:
	var telemetry := modules.get("telemetry") as DynResTelemetryOverlay
	if telemetry != null:
		telemetry.set_enabled(on)


## Enables/disables one module. Returns the module's real state afterwards
## (unsupported modules report false). Unknown names return false.
func set_module_enabled(module_name: String, on: bool) -> bool:
	if not modules.has(module_name):
		push_warning("DynRes2D: unknown module '" + module_name + "'")
		return false
	var actual := false
	match module_name:
		"dynamic_resolution":
			(modules[module_name] as DynResDynamicResolution).set_enabled(on)
			actual = on
		"upscaler":
			_want_upscaler = on
			if config.dynres_enabled:
				_set_upscaler_visual(on)
			actual = on
		"msaa_governor":
			(modules[module_name] as DynResMsaaGovernor).set_enabled(on)
			actual = on
		"post_fx_gates":
			(modules[module_name] as DynResPostFxGates).set_enabled(on)
			if on:
				(modules[module_name] as DynResPostFxGates).apply_scale(governor.current_scale)
			actual = on
		"telemetry":
			_want_telemetry = on
			if config.dynres_enabled:
				_set_telemetry_visual(on)
			actual = on
		"hud_protection":
			actual = (modules[module_name] as DynResHudProtection).set_enabled(on)
		"temporal_static":
			actual = (modules[module_name] as DynResTemporalStatic).set_enabled(on)
	module_toggled.emit(module_name, actual)
	return actual


## Master switch. Disabling restores the original render scale and MSAA
## and hides plugin passes; enabling reapplies the current proposal.
func set_dynres_enabled(on: bool) -> void:
	config.dynres_enabled = on
	if governor != null:
		governor.suspended = not on
	if on:
		_apply_scale(governor.current_scale)
		_set_upscaler_visual(_want_upscaler)
		_set_telemetry_visual(_want_telemetry)
	else:
		if provider != null and provider.has_method("restore"):
			provider.restore()
		_set_upscaler_visual(false)
		_set_telemetry_visual(false)
		var msaa := modules.get("msaa_governor") as DynResMsaaGovernor
		if msaa != null:
			msaa.restore()


func set_manual_scale(scale: float) -> void:
	if governor != null:
		governor.set_manual_scale(scale)


func set_suspended(suspended_now: bool) -> void:
	if governor != null:
		governor.suspended = suspended_now or not config.dynres_enabled


func get_scale() -> float:
	return governor.current_scale if governor != null else 1.0


func get_module(module_name: String) -> Node:
	return modules.get(module_name) as Node


## World viewport when using the SUBVIEWPORT provider (hosts add their
## world nodes here); null for other providers.
func get_world_viewport() -> SubViewport:
	if provider != null and provider.has_method("get_world_viewport"):
		return provider.get_world_viewport() as SubViewport
	return null


## Applies a preset resource (see DynResConfig.tv_low/pc_balanced/pixel_art).
func apply_config(new_config: DynResConfig) -> void:
	if new_config == null:
		return
	config = new_config
	governor.min_scale = config.min_scale
	governor.max_scale = config.max_scale
	governor.target_fps = config.target_fps
	set_module_enabled("upscaler", config.upscaler_enabled)
	var up := modules.get("upscaler") as DynResSpatialUpscaler
	if up != null:
		up.set_kernel(config.kernel)
		up.set_sharpen(config.sharpen)
	set_module_enabled("msaa_governor", config.msaa_governor_enabled)
	set_module_enabled("post_fx_gates", config.post_fx_gates_enabled)
	set_module_enabled("telemetry", config.telemetry_enabled)
	set_module_enabled("hud_protection", config.hud_protection_enabled)
	set_module_enabled("temporal_static", config.temporal_enabled)
	governor.set_manual_scale(config.initial_scale)
	set_module_enabled("dynamic_resolution", config.dynamic_resolution_enabled)
