extends Node
## Global application state: which screen is shown + the countdown engine.

signal state_changed(new_state: int)
signal timer_tick(time_left: float, total: float)
signal timer_finished
signal pause_changed(paused: bool)

enum State { CONFIG, TIMER, SOUND }

const MIN_MINUTES := 1
const MAX_MINUTES := 120
const ARROW_STEP := 5
const ARROW_MIN := 5
const DEFAULT_DURATION_MIN := 20

var state: int = State.CONFIG:
	set(value):
		if state == value:
			return
		state = value
		state_changed.emit(value)

var duration_minutes: int = DEFAULT_DURATION_MIN
var time_left: float = 0.0
var total_seconds: float = 0.0
var paused: bool = false:
	set(value):
		paused = value
		pause_changed.emit(value)

var _deadline_usec: int = 0
var _remaining_on_pause: float = 0.0


func _process(_delta: float) -> void:
	if state != State.TIMER or paused:
		return
	time_left = maxf(0.0, float(_deadline_usec - Time.get_ticks_usec()) / 1_000_000.0)
	timer_tick.emit(time_left, total_seconds)
	if time_left <= 0.0:
		timer_finished.emit()
		state = State.CONFIG


func start(minutes: int) -> void:
	duration_minutes = minutes
	total_seconds = float(minutes * 60)
	_remaining_on_pause = total_seconds
	_arm_deadline()
	time_left = total_seconds
	paused = false
	state = State.TIMER


func toggle_pause() -> void:
	if state != State.TIMER:
		return
	paused = not paused
	if paused:
		_remaining_on_pause = maxf(0.0, float(_deadline_usec - Time.get_ticks_usec()) / 1_000_000.0)
		time_left = _remaining_on_pause
	else:
		_arm_deadline()
		time_left = _remaining_on_pause


func stop() -> void:
	paused = false
	state = State.CONFIG


func _arm_deadline() -> void:
	_deadline_usec = Time.get_ticks_usec() + int(round(_remaining_on_pause * 1_000_000.0))
