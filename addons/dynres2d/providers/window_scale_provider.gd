class_name DynResWindowScaleProvider
extends Node
## Applies the scale through the window's content_scale_factor and
## restores the original value on release. Single owner of that property.

var current_scale: float = 1.0

var _original: float = 1.0
var _applied: bool = false


func apply_scale(scale: float) -> void:
	if not is_inside_tree() or get_window() == null:
		return
	if not _applied:
		_original = get_window().content_scale_factor
		_applied = true
	current_scale = scale
	get_window().content_scale_factor = scale


func restore() -> void:
	if _applied and is_inside_tree() and get_window() != null:
		get_window().content_scale_factor = _original
		_applied = false
	current_scale = _original
