extends Control
## Sound settings overlay: list with preview, custom import, back.

signal back_pressed

var _list: ItemList
var _entries: Array = []
var _dialog: FileDialog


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

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	vbox.add_child(top)
	var back := Button.new()
	back.icon = load("res://assets/icons/arrow-left.svg")
	back.expand_icon = true
	back.custom_minimum_size = Vector2(30, 26)
	back.add_theme_constant_override("icon_max_width", 16)
	back.pressed.connect(func(): back_pressed.emit())
	top.add_child(back)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(spacer)
	var title := Label.new()
	title.text = "Sound"
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top.add_child(title)

	_list = ItemList.new()
	_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list.add_theme_font_size_override("font_size", 13)
	_list.select_mode = ItemList.SELECT_SINGLE
	_list.item_selected.connect(_on_item_selected)
	vbox.add_child(_list)

	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 6)
	vbox.add_child(bottom)
	var preview := Button.new()
	preview.text = "Preview"
	preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview.pressed.connect(func(): SoundLibrary.play(_selected_path()))
	bottom.add_child(preview)
	var add_btn := Button.new()
	add_btn.text = "Add..."
	add_btn.pressed.connect(func(): _dialog.popup_centered())
	bottom.add_child(add_btn)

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


func _on_visibility() -> void:
	if visible:
		_rebuild()
	else:
		SoundLibrary.stop()


func _rebuild() -> void:
	_list.clear()
	_entries.clear()
	var current := SoundLibrary.resolve_selected()
	var last_cat := ""
	for e in SoundLibrary.list_sounds():
		if e.category != last_cat:
			last_cat = e.category
			_list.add_item("--- %s ---" % e.category)
			_list.set_item_disabled(_list.item_count - 1, true)
			_entries.append(null)
		_list.add_item(e.name)
		var idx := _list.item_count - 1
		_entries.append(e)
		if e.path == current:
			_list.select(idx)


func _on_item_selected(idx: int) -> void:
	if idx >= _entries.size() or _entries[idx] == null:
		return
	var entry: Dictionary = _entries[idx]
	SoundLibrary.stop()
	ConfigStore.set_sound_path("" if entry.path == SoundLibrary.DEFAULT_SOUND else entry.path)


func _selected_path() -> String:
	var sel := _list.get_selected_items()
	if sel.size() > 0 and _entries[sel[0]] != null:
		return _entries[sel[0]].path
	return SoundLibrary.resolve_selected()


func _on_file_selected(path: String) -> void:
	var dst := SoundLibrary.import_sound(path)
	ConfigStore.set_sound_path(dst)
	_rebuild()
	for i in _list.item_count:
		if _entries[i] != null and _entries[i].path == dst:
			_list.select(i)
			break
