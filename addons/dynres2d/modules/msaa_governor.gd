class_name DynResMsaaGovernor
extends Node
## Module: ties viewport MSAA to the render scale (cheap 2X MSAA at low
## scales, off near native). Stores and restores the previous setting.
## Disable this module if the host game already owns MSAA (e.g. via DynRes2D's
## sibling plugin SSAS-2D profiles) to avoid two owners fighting.

var is_enabled: bool = false

var _original: int = -1
var _last_scale: float = 1.0
var _target: Viewport
var _warned_unsupported: bool = false


func set_target_viewport(vp: Viewport) -> void:
	_target = vp
	if is_enabled:
		apply_scale(_last_scale)


func _vp() -> Viewport:
	if _target != null:
		return _target
	return get_viewport() if is_inside_tree() else null


func set_enabled(on: bool) -> void:
	is_enabled = on
	if on:
		apply_scale(_last_scale)
	else:
		restore()


func apply_scale(scale: float) -> void:
	_last_scale = scale
	var vp := _vp()
	if not is_enabled or vp == null:
		return
	if String(ProjectSettings.get_setting("rendering/renderer/rendering_method", "")) == "gl_compatibility":
		# 2D MSAA is not supported on the GLES3/Compatibility renderer.
		if not _warned_unsupported:
			_warned_unsupported = true
			push_warning("DynRes2D: 2D MSAA governor is inert on the OpenGL3 (Compatibility) renderer.")
		return
	if _original < 0:
		_original = vp.msaa_2d
	vp.msaa_2d = Viewport.MSAA_2X if scale <= 0.75 else Viewport.MSAA_DISABLED


func restore() -> void:
	var vp := _vp()
	if _original >= 0 and vp != null:
		vp.msaa_2d = _original as Viewport.MSAA
		_original = -1
