class_name DynResHudProtection
extends Node
## Module (prototype): keep the HUD/text at native resolution while the
## world renders low-res. Requires the SUBVIEWPORT provider separating
## world and UI layers, which this prototype does not provide yet, so the
## module reports itself unavailable instead of failing.

var is_enabled: bool = false
var supported: bool = false
var unavailable_reason: String = "Requires the SubViewport provider (not in this prototype). With the WINDOW provider everything is drawn in one viewport."

signal availability_changed(supported_now: bool)


## Returns false while unsupported; the game continues without the feature.
func set_enabled(on: bool) -> bool:
	if on and not supported:
		is_enabled = false
		push_warning("DynRes2D: HUD protection unavailable — " + unavailable_reason)
		availability_changed.emit(false)
		return false
	is_enabled = on
	availability_changed.emit(supported)
	return supported
