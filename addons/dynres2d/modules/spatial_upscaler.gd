class_name DynResSpatialUpscaler
extends Node
## Module: fullscreen spatial upscaling/sharpening pass (FSR1-style,
## spatial only — no temporal reconstruction, no ML).
## - WINDOW/HOST providers: a CanvasLayer ColorRect sampling the screen
##   texture (edge-adaptive sharpening over the engine-upscaled image).
## - SUBVIEWPORT provider: binds to the provider's display TextureRect
##   and truly reconstructs the low-resolution SubViewport texture at
##   display resolution. Disabling the module there leaves the TextureRect
##   with its default bilinear filtering.

const SHADER_PATH := "res://addons/dynres2d/shaders/upscale_spatial.gdshader"

var is_enabled: bool = false

var _layer: CanvasLayer
var _rect: ColorRect
var _display_rect: TextureRect
var _world_viewport: SubViewport
var _mat: ShaderMaterial
var _source_scale: float = 1.0
var _last_source_px: Vector2 = Vector2.ZERO
var _kernel_value: int = 2
var _sharpen_value: float = 0.35


func configure(cfg: DynResConfig, provider_node: Node = null) -> void:
	var shader := load(SHADER_PATH) as Shader
	if shader == null:
		push_warning("DynRes2D: upscaler shader not found at " + SHADER_PATH + " — module disabled.")
		return
	_kernel_value = cfg.kernel
	_sharpen_value = cfg.sharpen
	_mat = ShaderMaterial.new()
	_mat.shader = shader
	_mat.set_shader_parameter("kernel", cfg.kernel)
	_mat.set_shader_parameter("sharpen", cfg.sharpen)
	_mat.set_shader_parameter("source_scale", cfg.initial_scale)

	if provider_node != null and provider_node.has_method("get_world_viewport"):
		_world_viewport = provider_node.get_world_viewport() as SubViewport
		_display_rect = provider_node.get("display_rect") as TextureRect

	if _world_viewport != null and _display_rect != null:
		_mat.set_shader_parameter("use_screen_texture", false)
		_mat.set_shader_parameter("source_texture", _world_viewport.get_texture())
		_display_rect.material = _mat
	else:
		_mat.set_shader_parameter("use_screen_texture", true)
		_layer = CanvasLayer.new()
		_layer.layer = cfg.upscaler_layer
		_rect = ColorRect.new()
		_rect.material = _mat
		_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		_layer.add_child(_rect)
		add_child(_layer)
	set_enabled(cfg.upscaler_enabled)


func _process(_delta: float) -> void:
	if _mat == null:
		return
	var tex_size := Vector2.ZERO
	if _world_viewport != null:
		tex_size = Vector2(_world_viewport.size)
	elif get_viewport() != null:
		tex_size = Vector2(get_viewport().get_texture().get_size())
	if tex_size != Vector2.ZERO and tex_size != _last_source_px:
		_last_source_px = tex_size
		_mat.set_shader_parameter("source_px", tex_size)


func set_enabled(on: bool) -> void:
	is_enabled = on
	if _rect != null:
		_rect.visible = on
	if _display_rect != null:
		_display_rect.material = _mat if on else null
	set_process(_mat != null and on)


func set_kernel(kernel: int) -> void:
	_kernel_value = kernel
	if _mat != null:
		_mat.set_shader_parameter("kernel", kernel)


func get_kernel() -> int:
	return _kernel_value


func set_sharpen(amount: float) -> void:
	_sharpen_value = amount
	if _mat != null:
		_mat.set_shader_parameter("sharpen", amount)


func get_sharpen_amount() -> float:
	return _sharpen_value


func set_source_scale(scale: float) -> void:
	_source_scale = scale
	if _mat != null:
		_mat.set_shader_parameter("source_scale", scale)
