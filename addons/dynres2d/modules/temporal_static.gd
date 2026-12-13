class_name DynResTemporalStatic
extends Node
## Module (experimental stub): temporal accumulation for static areas only.
## A real implementation needs ping-pong history viewports and motion
## handling; in fast 2D gameplay it ghosts sprites/particles, so this
## prototype keeps it unavailable and off by default.

var is_enabled: bool = false
var supported: bool = false
var unavailable_reason: String = "Requires SubViewport ping-pong history buffers (not in this prototype). Spatial upscaling is the supported path."

signal availability_changed(supported_now: bool)


func set_enabled(on: bool) -> bool:
	if on and not supported:
		is_enabled = false
		push_warning("DynRes2D: temporal accumulation unavailable — " + unavailable_reason)
		availability_changed.emit(false)
		return false
	is_enabled = on
	availability_changed.emit(supported)
	return supported
