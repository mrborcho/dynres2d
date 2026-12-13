class_name DynResDynamicResolution
extends Node
## Module: automatic render-scale adjustment. It only toggles the
## governor's auto mode; manual scale changes still go through the root.

var is_enabled: bool = false

var _governor: DynResGovernor


func configure(governor: DynResGovernor) -> void:
	_governor = governor


func set_enabled(on: bool) -> void:
	is_enabled = on
	if _governor != null:
		_governor.auto_enabled = on
		if on:
			_governor.clear_manual_override()
