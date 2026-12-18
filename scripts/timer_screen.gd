extends Control
## Timer screen: frameless circle with a depleting progress ring.

var _label: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	visible = false

	_label = Label.new()
	_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 48)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)

	AppState.timer_tick.connect(_on_tick)


func _on_tick(left: float, _total: float) -> void:
	if left >= 60.0:
		_label.text = "%dm" % ceili(left / 60.0)
	else:
		_label.text = "%ds" % int(left)
	queue_redraw()


func _draw() -> void:
	var c := size / 2.0
	var r := minf(size.x, size.y) / 2.0 - 6.0
	draw_circle(c, r, Color(0.10, 0.11, 0.14, 0.92))
	var frac := 1.0
	if AppState.total_seconds > 0.0:
		frac = clampf(AppState.time_left / AppState.total_seconds, 0.0, 1.0)
	draw_arc(c, r - 6.0, -PI / 2.0, -PI / 2.0 + TAU, 128, Color(1, 1, 1, 0.07), 7.0, true)
	var col := Color(0.36, 0.74, 0.97, 0.30 if AppState.paused else 0.95)
	draw_arc(c, r - 6.0, -PI / 2.0, -PI / 2.0 + TAU * frac, 128, col, 7.0, true)
