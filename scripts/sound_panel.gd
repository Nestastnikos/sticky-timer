extends Control
## Sound settings overlay: pick a sound, preview it, confirm explicitly.

signal back_pressed

const ACCENT := Color(0.36, 0.74, 0.97)
const CONFIRMED_BG := Color(0.36, 0.74, 0.97, 0.25)
const CLEAR_BG := Color(0, 0, 0, 0)

var _list: ItemList
var _entries: Array = []
var _draft_path: String = ""
var _confirm_btn: Button
var _dialog: FileDialog
var _tex_check: Texture2D = preload("res://assets/icons/check.svg")


func _ready() -> void:
	visible = false
	visibility_changed.connect(_on_visibility)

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
	vbox.add_theme_constant_override("separation", 8)
	panel.add_child(vbox)

	# Top row: back button left (full row height), title anchored to exact center.
	var top := Control.new()
	top.custom_minimum_size = Vector2(0, 26)
	vbox.add_child(top)
	var back := Button.new()
	back.icon = load("res://assets/icons/back.svg")
	back.expand_icon = true
	back.custom_minimum_size = Vector2(30, 26)
	back.add_theme_constant_override("icon_max_width", 16)
	back.pressed.connect(func(): back_pressed.emit())
	top.add_child(back)
	back.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	var title := Label.new()
	title.text = "Sounds"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top.add_child(title)
	title.set_anchors_and_offsets_preset(Control.PRESET_CENTER)

	_list = ItemList.new()
	_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list.add_theme_font_size_override("font_size", 13)
	_list.select_mode = ItemList.SELECT_SINGLE
	_list.item_selected.connect(_on_item_selected)
	_list.item_activated.connect(_on_item_activated)
	vbox.add_child(_list)

	# Bottom row: add, play, confirm.
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 8)
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(bottom)

	var add_btn := _icon_button("res://assets/icons/plus.svg")
	add_btn.pressed.connect(func(): _dialog.popup_centered())
	bottom.add_child(add_btn)

	var play_btn := _icon_button("res://assets/icons/speaker.svg")
	play_btn.pressed.connect(_on_play_pressed)
	bottom.add_child(play_btn)

	_confirm_btn = _icon_button("res://assets/icons/check.svg")
	for state in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color"]:
		_confirm_btn.add_theme_color_override(state, ACCENT)
	_confirm_btn.add_theme_color_override("icon_disabled_color", Color(0.36, 0.74, 0.97, 0.35))
	_confirm_btn.pressed.connect(_on_confirm_pressed)
	bottom.add_child(_confirm_btn)

	_dialog = FileDialog.new()
	_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_dialog.use_native_dialog = true
	_dialog.filters = PackedStringArray([
		"*.oga,*.ogg ; Ogg audio",
		"*.wav ; WAV audio",
		"*.mp3 ; MP3 audio",
	])
	_dialog.file_selected.connect(_on_file_selected)
	add_child(_dialog)


func _icon_button(icon_path: String) -> Button:
	var btn := Button.new()
	btn.icon = load(icon_path)
	btn.expand_icon = true
	btn.custom_minimum_size = Vector2(32, 32)
	btn.add_theme_constant_override("icon_max_width", 24)
	var padded := StyleBoxEmpty.new()
	padded.set_content_margin_all(6)
	btn.add_theme_stylebox_override("normal", padded)
	btn.add_theme_stylebox_override("focus", padded)
	btn.add_theme_stylebox_override("disabled", padded)
	btn.add_theme_stylebox_override("hover", _hover_box(0.15))
	btn.add_theme_stylebox_override("pressed", _hover_box(0.24))
	return btn


func _hover_box(alpha: float) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 1, 1, alpha)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(6)
	return sb


func _confirmed_path() -> String:
	return SoundLibrary.resolve_selected()


func _on_visibility() -> void:
	if visible:
		_draft_path = _confirmed_path()
		_rebuild()
	else:
		SoundLibrary.stop()


func _rebuild() -> void:
	_list.clear()
	_entries.clear()
	var confirmed := _confirmed_path()
	if _draft_path.is_empty():
		_draft_path = confirmed
	var last_cat := ""
	var selected_idx := -1
	for e in SoundLibrary.list_sounds():
		if e.category != last_cat:
			last_cat = e.category
			_list.add_item("--- %s ---" % e.category)
			_list.set_item_disabled(_list.item_count - 1, true)
			_entries.append(null)
		_list.add_item(e.name)
		var idx := _list.item_count - 1
		_entries.append(e)
		if e.path == _draft_path:
			selected_idx = idx
	if selected_idx >= 0:
		_list.select(selected_idx)
		_center_item.call_deferred(selected_idx)
	_refresh_confirmed_marker()
	_refresh_confirm_state()


func _center_item(idx: int) -> void:
	var rect := _list.get_item_rect(idx)
	var bar := _list.get_v_scroll_bar()
	var target := rect.position.y + rect.size.y / 2.0 - _list.size.y / 2.0
	bar.value = clampf(target, 0.0, bar.max_value)


func _refresh_confirmed_marker() -> void:
	var confirmed := _confirmed_path()
	var sel := _list.get_selected_items()
	var sel_idx: int = sel[0] if sel.size() > 0 else -1
	for i in _list.item_count:
		var e = _entries[i]
		if e == null:
			continue
		var is_confirmed: bool = e.path == confirmed
		_list.set_item_icon(i, _tex_check if is_confirmed else null)
		var gray: bool = is_confirmed and i != sel_idx
		_list.set_item_custom_bg_color(i, CONFIRMED_BG if gray else CLEAR_BG)


func _refresh_confirm_state() -> void:
	_confirm_btn.disabled = _draft_path == _confirmed_path()


func move_selection(delta_items: int) -> void:
	var sel := _list.get_selected_items()
	var idx: int = sel[0] if sel.size() > 0 else -1
	if idx < 0:
		return
	var step := 1 if delta_items >= 0 else -1
	var remaining := absi(delta_items)
	var cur := idx
	while remaining > 0:
		var nxt := cur + step
		if nxt < 0 or nxt >= _entries.size():
			break
		cur = nxt
		if _entries[nxt] == null:
			continue
		remaining -= 1
	if cur == idx:
		return
	_list.select(cur)
	_on_item_selected(cur)
	_center_item.call_deferred(cur)


func open_add_dialog() -> void:
	_dialog.popup_centered()


func play_selected() -> void:
	_on_play_pressed()


func confirm_selection() -> void:
	if _confirm_btn.disabled:
		return
	_on_confirm_pressed()


func _on_item_selected(idx: int) -> void:
	if idx >= _entries.size() or _entries[idx] == null:
		return
	var entry: Dictionary = _entries[idx]
	_draft_path = entry.path
	_refresh_confirmed_marker()
	_refresh_confirm_state()


func _on_item_activated(idx: int) -> void:
	if idx >= _entries.size() or _entries[idx] == null:
		return
	var entry: Dictionary = _entries[idx]
	if entry.path == _confirmed_path():
		return
	_confirm(entry.path)


func _on_play_pressed() -> void:
	SoundLibrary.play(_draft_path)


func _on_confirm_pressed() -> void:
	_confirm(_draft_path)


func _confirm(path: String) -> void:
	ConfigStore.set_sound_path("" if path == SoundLibrary.DEFAULT_SOUND else path)
	_draft_path = SoundLibrary.resolve_selected()
	_rebuild()
	SoundLibrary.play(_draft_path)
	_refresh_confirmed_marker()
	_refresh_confirm_state()


func _on_file_selected(path: String) -> void:
	_draft_path = SoundLibrary.import_sound(path)
	_rebuild()
