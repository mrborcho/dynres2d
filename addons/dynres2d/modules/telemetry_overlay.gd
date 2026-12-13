class_name DynResTelemetryOverlay
extends CanvasLayer
## Module: small debug readout (fps, frame ms, scale, module states).
## Purely visual; disabling it changes nothing else.

var is_enabled: bool = false

var _label: Label


func _ready() -> void:
	layer = 40
	_label = Label.new()
	_label.position = Vector2(12, 636)
	var settings := LabelSettings.new()
	settings.font_size = 18
	settings.font_color = Color(0.85, 0.95, 1.0)
	settings.outline_size = 6
	settings.outline_color = Color(0, 0, 0, 0.85)
	_label.label_settings = settings
	_label.visible = false
	add_child(_label)


func set_enabled(on: bool) -> void:
	is_enabled = on
	if _label != null:
		_label.visible = on


func set_stats(fps: float, frame_ms: float, scale: float, lines: PackedStringArray) -> void:
	if _label == null:
		return
	var text := "DynRes2D  %.0f fps · %.1f ms · escala %.2f" % [fps, frame_ms, scale]
	for line in lines:
		text += "\n" + line
	_label.text = text
