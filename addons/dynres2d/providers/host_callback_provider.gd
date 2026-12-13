class_name DynResHostCallbackProvider
extends Node
## Does not touch the window at all: it only *proposes* scales. The host
## game applies them through its own quality system (the Pulso Neón mode).
## This is the zero-conflict integration path.

signal scale_requested(scale: float)

var current_scale: float = 1.0


func apply_scale(scale: float) -> void:
	current_scale = scale
	scale_requested.emit(scale)


func restore() -> void:
	current_scale = 1.0
	scale_requested.emit(1.0)
