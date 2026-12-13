class_name DynResSubViewportProvider
extends Node
## True dynamic-resolution provider: the world renders inside a
## SubViewport sized by the current scale, and a fullscreen TextureRect
## in the main viewport displays it. The SpatialUpscaler module binds its
## material to that TextureRect, so reconstruction happens at display
## resolution sampling the low-resolution source texture.
## Hosts add their world nodes into get_world_viewport().

var current_scale: float = 1.0
var base_size: Vector2i = Vector2i(1280, 720)

var world_viewport: SubViewport
var display_rect: TextureRect

var _layer: CanvasLayer


func _ready() -> void:
	world_viewport = SubViewport.new()
	world_viewport.name = "DynResWorld"
	world_viewport.size = base_size
	world_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(world_viewport)

	_layer = CanvasLayer.new()
	_layer.layer = 1
	add_child(_layer)
	display_rect = TextureRect.new()
	display_rect.texture = world_viewport.get_texture()
	display_rect.stretch_mode = TextureRect.STRETCH_SCALE
	display_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	display_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	display_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_layer.add_child(display_rect)


func get_world_viewport() -> SubViewport:
	return world_viewport


func apply_scale(scale: float) -> void:
	current_scale = scale
	if world_viewport != null:
		world_viewport.size = Vector2i(
			maxi(2, int(round(float(base_size.x) * scale))),
			maxi(2, int(round(float(base_size.y) * scale))))


func restore() -> void:
	current_scale = 1.0
	if world_viewport != null:
		world_viewport.size = base_size
