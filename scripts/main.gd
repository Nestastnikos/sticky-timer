extends Control
## Root: wires screens to AppState, owns the right-click quit menu.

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
	_apply_state(AppState.state)


func _on_start_pressed(minutes: int) -> void:
	SoundLibrary.stop()
	ConfigStore.set_last_duration(minutes)
	AppState.start(minutes)


func _on_timer_finished() -> void:
	SoundLibrary.play(SoundLibrary.resolve_selected())


func _on_state_changed(_s: int) -> void:
	_apply_state(AppState.state)


func _apply_state(s: int) -> void:
	_config.visible = s == AppState.State.CONFIG
	_timer.visible = s == AppState.State.TIMER
	_sounds.visible = s == AppState.State.SOUND


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		_menu.position = Vector2i(event.position).clamp(Vector2i.ZERO, Vector2i(size) - Vector2i(72, 40))
		_menu.popup()
