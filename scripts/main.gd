extends Control
## Root: wires screens to AppState, owns the right-click quit menu,
## enforces per-screen window sizing, and routes configurable keybinds.

const CONFIG_MIN_SIZE := Vector2i(220, 220)
const TIMER_MIN_SIZE := Vector2i(125, 125)
const MOVE_STEP := 10.0

var _config_size := CONFIG_MIN_SIZE
var _timer_size := CONFIG_MIN_SIZE
var _move_accum := Vector2.ZERO

@onready var _config: Control = $ConfigScreen
@onready var _timer: Control = $TimerScreen
@onready var _sounds: Control = $SoundPanel
@onready var _menu: PopupMenu = $QuitMenu


func _ready() -> void:
	AppState.state_changed.connect(_on_state_changed)
	AppState.timer_finished.connect(_on_timer_finished)
	_config.start_pressed.connect(_on_start_pressed)
	_config.settings_pressed.connect(func(): AppState.state = AppState.State.SOUND)
	_timer.pause_pressed.connect(func(): AppState.toggle_pause())
	_timer.stop_pressed.connect(func(): AppState.stop())
	_sounds.back_pressed.connect(func(): AppState.state = AppState.State.CONFIG)
	if _menu.item_count == 0:
		_menu.add_item("Quit")
	_menu.id_pressed.connect(func(_id): get_tree().quit())
	get_window().size_changed.connect(_on_window_resized)
	_apply_state(AppState.state)


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var state := AppState.state
	if state == AppState.State.TIMER or state == AppState.State.SOUND:
		if _consume_key(event):
			get_viewport().set_input_as_handled()
	elif state == AppState.State.CONFIG:
		# Letters and punctuation binds stay pre-GUI so they work while the
		# minutes field is focused; bare digits remain GUI-first for typing
		# and count prefixes.
		if not KeyBinds.is_count_digit(event) and _consume_key(event):
			get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and _consume_key(event):
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		_menu.position = Vector2i(event.position).clamp(Vector2i.ZERO, Vector2i(size) - Vector2i(72, 40))
		_menu.popup()


func _process(delta: float) -> void:
	var dir := Vector2.ZERO
	if KeyBinds.is_move_held("move_left"):
		dir.x -= 1.0
	if KeyBinds.is_move_held("move_right"):
		dir.x += 1.0
	if KeyBinds.is_move_held("move_up"):
		dir.y -= 1.0
	if KeyBinds.is_move_held("move_down"):
		dir.y += 1.0
	if dir == Vector2.ZERO:
		_move_accum = Vector2.ZERO
		return
	_move_accum += dir * KeyBinds.MOVE_SPEED * delta
	var step := Vector2i(_move_accum.round())
	if step != Vector2i.ZERO:
		_move_accum -= Vector2(step)
		get_window().position += step


func _on_start_pressed(minutes: int) -> void:
	SoundLibrary.stop()
	ConfigStore.set_last_duration(minutes)
	AppState.start(minutes)


func _on_timer_finished() -> void:
	SoundLibrary.play(SoundLibrary.resolve_selected())


func _on_state_changed(_s: int) -> void:
	_apply_state(AppState.state)


func _apply_state(s: int) -> void:
	KeyBinds.clear_held()
	_config.visible = s == AppState.State.CONFIG
	_timer.visible = s == AppState.State.TIMER
	_sounds.visible = s == AppState.State.SOUND
	var win := get_window()
	if s == AppState.State.TIMER:
		win.min_size = TIMER_MIN_SIZE
		win.size = _timer_size
	else:
		win.min_size = CONFIG_MIN_SIZE
		win.size = _config_size


func _on_window_resized() -> void:
	if AppState.state == AppState.State.TIMER:
		_timer_size = get_window().size
	else:
		_config_size = get_window().size


func _consume_key(event: InputEventKey) -> bool:
	if event.echo:
		return KeyBinds.echo_is_move(event)
	if not event.pressed:
		return KeyBinds.release(event) != ""
	var res := KeyBinds.feed(event, AppState.state)
	if res.is_empty():
		return false
	var action: String = res["action"]
	var count: int = res["count"]
	_route_key(action, count)
	if action in KeyBinds.MOVE_ACTIONS:
		KeyBinds.set_move_held(action, true)
	return true


func _route_key(action: String, count: int) -> void:
	match AppState.state:
		AppState.State.TIMER:
			match action:
				"timer_pause_resume":
					AppState.toggle_pause()
				"timer_stop":
					AppState.stop()
		AppState.State.CONFIG:
			match action:
				"config_left":
					_config.adjust(-AppState.ARROW_STEP * count)
				"config_right":
					_config.adjust(AppState.ARROW_STEP * count)
				"config_start":
					_config.try_start()
				"config_quit":
					get_tree().quit()
				"config_sounds":
					AppState.state = AppState.State.SOUND
		AppState.State.SOUND:
			match action:
				"sound_down":
					_sounds.move_selection(count)
				"sound_up":
					_sounds.move_selection(-count)
				"sound_confirm":
					_sounds.confirm_selection()
				"sound_play":
					_sounds.play_selected()
				"sound_add":
					_sounds.open_add_dialog()
				"sound_back":
					AppState.state = AppState.State.CONFIG
	match action:
		"move_left":
			_move_step(Vector2.LEFT, count)
		"move_right":
			_move_step(Vector2.RIGHT, count)
		"move_up":
			_move_step(Vector2.UP, count)
		"move_down":
			_move_step(Vector2.DOWN, count)
		"move_center":
			_center_window()


func _move_step(dir: Vector2, count: int) -> void:
	get_window().position += Vector2i(dir * (MOVE_STEP * count))


func _center_window() -> void:
	var win := get_window()
	var spos := DisplayServer.screen_get_position(win.current_screen)
	var ssize := DisplayServer.screen_get_size(win.current_screen)
	win.position = spos + (ssize - win.size) / 2
