class_name DynResConfig
extends Resource
## Feature flags + parameters for DynRes2D. Every module can be toggled
## independently; unsupported modules stay off instead of failing.

enum Provider { WINDOW, HOST_CALLBACK, SUBVIEWPORT }

@export var dynres_enabled: bool = true
@export var dynamic_resolution_enabled: bool = true
@export var upscaler_enabled: bool = true
@export var msaa_governor_enabled: bool = true
@export var post_fx_gates_enabled: bool = false
@export var temporal_enabled: bool = false
@export var hud_protection_enabled: bool = false
@export var telemetry_enabled: bool = true

@export var provider: int = Provider.WINDOW
@export var target_fps: float = 60.0
@export var min_scale: float = 0.5
@export var max_scale: float = 1.0
@export var initial_scale: float = 0.65
@export var upscaler_layer: int = 25
## 0 = bilinear (pass-through), 1 = clamped bicubic, 2 = bicubic + adaptive sharpen, 3 = nearest
@export var kernel: int = 2
@export var sharpen: float = 0.35


static func tv_low() -> DynResConfig:
	var c := DynResConfig.new()
	c.dynamic_resolution_enabled = true
	c.upscaler_enabled = true
	c.msaa_governor_enabled = true
	c.post_fx_gates_enabled = false
	c.temporal_enabled = false
	c.hud_protection_enabled = false
	c.telemetry_enabled = true
	c.provider = Provider.WINDOW
	c.initial_scale = 0.6
	c.kernel = 2
	c.sharpen = 0.5
	return c


static func pc_balanced() -> DynResConfig:
	var c := DynResConfig.new()
	c.dynamic_resolution_enabled = true
	c.upscaler_enabled = true
	c.msaa_governor_enabled = false
	c.post_fx_gates_enabled = false
	c.temporal_enabled = false
	c.hud_protection_enabled = false
	c.telemetry_enabled = true
	c.provider = Provider.WINDOW
	c.initial_scale = 0.85
	c.kernel = 2
	c.sharpen = 0.3
	return c


static func pixel_art() -> DynResConfig:
	var c := DynResConfig.new()
	c.dynamic_resolution_enabled = false
	c.upscaler_enabled = false
	c.msaa_governor_enabled = false
	c.post_fx_gates_enabled = false
	c.temporal_enabled = false
	c.hud_protection_enabled = true
	c.telemetry_enabled = true
	c.provider = Provider.WINDOW
	c.initial_scale = 1.0
	c.kernel = 3
	c.sharpen = 0.0
	return c
