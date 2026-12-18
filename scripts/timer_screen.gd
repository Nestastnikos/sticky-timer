extends Control
## Timer screen: frameless circle with a depleting progress ring.

signal pause_pressed
signal stop_pressed

var _label: Label
var _pause_btn: Button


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

	var bottom := CenterContainer.new()
	add_child(bottom)
	bottom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_top = -64.0
	bottom.offset_bottom = -20.0
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	bottom.add_child(row)

	_pause_btn = Button.new()
	_pause_btn.text = "Pause"
	_pause_btn.custom_minimum_size = Vector2(72, 28)
	_pause_btn.pressed.connect(func(): pause_pressed.emit())
	row.add_child(_pause_btn)

	var stop_btn := Button.new()
	stop_btn.text = "Stop"
	stop_btn.custom_minimum_size = Vector2(72, 28)
	stop_btn.pressed.connect(func(): stop_pressed.emit())
	row.add_child(stop_btn)

	AppState.timer_tick.connect(_on_tick)


func _on_tick(left: float, _total: float) -> void:
	if left >= 60.0:
		_label.text = "%dm" % ceili(left / 60.0)
	else:
		_label.text = "%ds" % int(left)
	_pause_btn.text = "Resume" if AppState.paused else "Pause"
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
