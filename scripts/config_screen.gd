extends Control
## Config screen: time entry, arrows, start, sound settings, close.

signal start_pressed(minutes: int)
signal settings_pressed

var _line: LineEdit
var _start_btn: Button


func _ready() -> void:
	var panel := PanelContainer.new()
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.12, 0.13, 0.16, 0.97)
	sb.set_corner_radius_all(18)
	sb.set_border_width_all(1)
	sb.border_color = Color(1, 1, 1, 0.08)
	sb.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", sb)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	# Top row: spacer, sound settings, close.
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	vbox.add_child(top)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(spacer)
	var sound_btn := Button.new()
	sound_btn.icon = load("res://assets/icons/note.svg")
	sound_btn.expand_icon = true
	sound_btn.custom_minimum_size = Vector2(30, 26)
	sound_btn.add_theme_constant_override("icon_max_width", 16)
	sound_btn.pressed.connect(func(): settings_pressed.emit())
	top.add_child(sound_btn)
	var close_btn := Button.new()
	close_btn.icon = load("res://assets/icons/x.svg")
	close_btn.expand_icon = true
	close_btn.custom_minimum_size = Vector2(26, 26)
	close_btn.add_theme_constant_override("icon_max_width", 14)
	close_btn.pressed.connect(func(): get_tree().quit())
	top.add_child(close_btn)

	# Middle: arrows around the minutes entry, vertically centered.
	var center := CenterContainer.new()
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(center)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	center.add_child(row)

	var dec := Button.new()
	dec.icon = load("res://assets/icons/arrow-left.svg")
	dec.expand_icon = true
	dec.custom_minimum_size = Vector2(38, 44)
	dec.add_theme_constant_override("icon_max_width", 22)
	dec.pressed.connect(func(): _set_minutes(_current_minutes() - AppState.ARROW_STEP))
	row.add_child(dec)

	_line = LineEdit.new()
	_line.text = str(ConfigStore.last_duration)
	_line.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_line.max_length = 3
	_line.custom_minimum_size = Vector2(64, 44)
	_line.add_theme_font_size_override("font_size", 24)
	_line.text_changed.connect(_on_text_changed)
	_line.focus_exited.connect(_on_focus_exited)
	row.add_child(_line)

	var inc := Button.new()
	inc.icon = load("res://assets/icons/arrow-right.svg")
	inc.expand_icon = true
	inc.custom_minimum_size = Vector2(38, 44)
	inc.add_theme_constant_override("icon_max_width", 22)
	inc.pressed.connect(func(): _set_minutes(_current_minutes() + AppState.ARROW_STEP))
	row.add_child(inc)

	# Bottom: start.
	_start_btn = Button.new()
	_start_btn.text = "Start"
	_start_btn.custom_minimum_size = Vector2(0, 42)
	_start_btn.add_theme_font_size_override("font_size", 18)
	_start_btn.pressed.connect(_on_start)
	vbox.add_child(_start_btn)

	_on_text_changed(_line.text)


func adjust(delta_minutes: int) -> void:
	_set_minutes(_current_minutes() + delta_minutes)


func try_start() -> void:
	_on_start()


func _current_minutes() -> int:
	var v := _line.text.to_int()
	if v <= 0:
		v = ConfigStore.last_duration
	return v


func _set_minutes(v: int) -> void:
	_line.text = str(clampi(v, AppState.ARROW_MIN, AppState.MAX_MINUTES))
	_on_text_changed(_line.text)


func _on_text_changed(t: String) -> void:
	var cleaned := _digits_only(t)
	if cleaned != t:
		_line.text = cleaned
		_line.caret_column = cleaned.length()
	_start_btn.disabled = cleaned.is_empty() or cleaned.to_int() <= 0


func _on_focus_exited() -> void:
	if not _line.text.is_empty():
		_line.text = str(clampi(_line.text.to_int(), AppState.MIN_MINUTES, AppState.MAX_MINUTES))


func _digits_only(t: String) -> String:
	var out := ""
	for ch in t:
		if ch >= "0" and ch <= "9":
			out += ch
	while out.length() > 1 and out.begins_with("0"):
		out = out.substr(1)
	return out


func _on_start() -> void:
	if _start_btn.disabled:
		return
	var minutes := clampi(_line.text.to_int(), AppState.MIN_MINUTES, AppState.MAX_MINUTES)
	start_pressed.emit(minutes)