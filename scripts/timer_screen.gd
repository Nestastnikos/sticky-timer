extends Control
## Timer screen: frameless circle with a depleting progress ring.

signal pause_pressed
signal stop_pressed

const ICON_PAUSE := "res://assets/icons/pause.svg"
const ICON_PLAY := "res://assets/icons/play.svg"
const ICON_STOP := "res://assets/icons/stop.svg"

var _label: Label
var _pause_btn: Button
var _icon_pause: Texture2D = preload(ICON_PAUSE)
var _icon_play: Texture2D = preload(ICON_PLAY)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	visible = false

	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 2)
	center.add_child(vbox)

	_label = Label.new()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 48)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(_label)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(row)

	_pause_btn = _icon_button(ICON_PAUSE)
	_pause_btn.pressed.connect(func(): pause_pressed.emit())
	row.add_child(_pause_btn)

	var stop_btn := _icon_button(ICON_STOP)
	stop_btn.pressed.connect(func(): stop_pressed.emit())
	row.add_child(stop_btn)

	AppState.timer_tick.connect(_on_tick)
	AppState.pause_changed.connect(_on_pause_changed)
	resized.connect(_on_resized)


func _on_pause_changed(paused: bool) -> void:
	_pause_btn.icon = _icon_play if paused else _icon_pause
	queue_redraw()


func _on_resized() -> void:
	var fs := int(clampf(minf(size.x, size.y) * 0.22, 20.0, 48.0))
	_label.add_theme_font_size_override("font_size", fs)
	queue_redraw()


func _icon_button(icon_path: String) -> Button:
	var btn := Button.new()
	btn.icon = load(icon_path)
	btn.expand_icon = true
	btn.custom_minimum_size = Vector2(28, 28)
	btn.add_theme_constant_override("icon_max_width", 20)
	var padded := StyleBoxEmpty.new()
	padded.set_content_margin_all(6)
	btn.add_theme_stylebox_override("normal", padded)
	btn.add_theme_stylebox_override("focus", padded)
	btn.add_theme_stylebox_override("disabled", padded)
	var hover := _hover_box(0.15)
	btn.add_theme_stylebox_override("hover", hover)
	var pressed := _hover_box(0.24)
	btn.add_theme_stylebox_override("pressed", pressed)
	return btn


func _hover_box(alpha: float) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 1, 1, alpha)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(6)
	return sb


func _on_tick(left: float, _total: float) -> void:
	if left >= 60.0:
		_label.text = "%dm" % ceili(left / 60.0)
	else:
		_label.text = "%ds" % int(left)
	queue_redraw()


func _draw() -> void:
	var c := size / 2.0
	var rx := size.x / 2.0 - 6.0
	var ry := size.y / 2.0 - 6.0
	var frac := 1.0
	if AppState.total_seconds > 0.0:
		frac = clampf(AppState.time_left / AppState.total_seconds, 0.0, 1.0)
	draw_colored_polygon(_ellipse_points(c, rx, ry, 0.0, 1.0), Color(0.10, 0.11, 0.14, 0.92))
	draw_polyline(
		_ellipse_points(c, rx - 6.0, ry - 6.0, 0.0, 1.0), Color(1, 1, 1, 0.07), 7.0, true)
	var col := Color(0.36, 0.74, 0.97, 0.30 if AppState.paused else 0.95)
	draw_polyline(_ellipse_points(c, rx - 6.0, ry - 6.0, 1.0 - frac, 1.0), col, 7.0, true)


func _ellipse_points(center: Vector2, rx: float, ry: float, from_frac: float, to_frac: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	var sweep := absf(to_frac - from_frac)
	var count := maxi(2, int(round(sweep * 128.0)))
	for i in count + 1:
		var a := -PI / 2.0 + TAU * (from_frac + sweep * float(i) / float(count))
		points.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	return points
