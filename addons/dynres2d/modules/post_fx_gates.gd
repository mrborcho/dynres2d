class_name DynResPostFxGates
extends Node
## Module: shows/hides registered fullscreen passes based on the current
## render scale, so expensive passes switch off at low-end tiers. It only
## toggles visibility of nodes the host registered explicitly.

var is_enabled: bool = false

var _gates: Dictionary = {}  # id -> {node: Node, max_scale: float, base_visible: bool}
var _last_scale: float = 1.0


func register_pass(id: String, node: Node, max_scale_inclusive: float) -> void:
	_gates[id] = {
		"node": node,
		"max_scale": max_scale_inclusive,
		"base_visible": node.visible if node is CanvasItem else true,
	}
	_apply()


func unregister_pass(id: String) -> void:
	_gates.erase(id)


func set_enabled(on: bool) -> void:
	is_enabled = on
	_apply()


func apply_scale(scale: float) -> void:
	_last_scale = scale
	_apply()


func _apply() -> void:
	for id in _gates.keys():
		var gate: Dictionary = _gates[id]
		var node := gate["node"] as Node
		if node == null or not is_instance_valid(node):
			continue
		var within: bool = _last_scale <= float(gate["max_scale"])
		node.visible = bool(gate["base_visible"]) and (within or not is_enabled) if node is CanvasItem else node.visible
