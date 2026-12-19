extends Node
## Configurable keybinds: built-in defaults + [keybinds] overrides in
## user://settings.cfg. Values use "Modifier+...+KeyName" syntax, e.g.
## "Ctrl+O", "Space", "Escape", "BackSlash", "Left", "Shift+0".
## The section is read once at startup; changes require an app restart.

const SAVE_PATH := "user://settings.cfg"
const MOVE_SPEED := 60.0  # px per second while a move key is held
const MOVE_ACTIONS := ["move_left", "move_right", "move_up", "move_down"]
const COUNT_ACTIONS := ["config_left", "config_right", "sound_down", "sound_up", "move_left", "move_right", "move_up", "move_down"]

const DEFAULTS := {
	"timer_pause_resume": "Space",
	"timer_stop": "S",
	"config_left": "H",
	"config_right": "L",
	"config_start": "S",
	"config_quit": "Escape",
	"config_sounds": "BackSlash",
	"sound_down": "J",
	"sound_up": "K",
	"sound_confirm": "Space",
	"sound_play": "P",
	"sound_back": "Ctrl+O",
	"move_left": "Left",
	"move_right": "Right",
	"move_up": "Up",
	"move_down": "Down",
	"move_center": "Shift+0",
}

var _binds: Dictionary = {}
var _count_text := ""
var _held := {}


func _ready() -> void:
	for action in DEFAULTS:
		_binds[action] = _parse(DEFAULTS[action])
	var cf := ConfigFile.new()
	if cf.load(SAVE_PATH) != OK or not cf.has_section("keybinds"):
		return
	for action in _binds:
		var desc := String(cf.get_value("keybinds", action, ""))
		if desc.is_empty():
			continue
		var parsed := _parse(desc)
		if parsed.is_empty():
			push_warning("keybinds: invalid binding '%s' for '%s', keeping default" % [desc, action])
		else:
			_binds[action] = parsed


## Feed a pressed key; returns {"action": String, "count": int} or {} when
## unmatched. Digits accumulate a vim-style count prefix for the next
## countable command (h/l/j/k/arrows).
func feed(event: InputEventKey) -> Dictionary:
	if event.echo or not event.pressed:
		return {}
	var action := _match(event)
	if action.is_empty():
		if _is_count_digit(event):
			_count_text += str(event.keycode - KEY_0)
		else:
			_count_text = ""
		return {}
	var count := maxi(1, _count_text.to_int())
	_count_text = ""
	if action not in COUNT_ACTIONS:
		count = 1
	return {"action": action, "count": count}


## Match a released key; clears held state for move keys and returns the
## action name ("" when not a move key).
func release(event: InputEventKey) -> String:
	var action := _match(event)
	if action in MOVE_ACTIONS:
		set_move_held(action, false)
		return action
	return ""


func echo_is_move(event: InputEventKey) -> bool:
	return event.echo and _match(event) in MOVE_ACTIONS


func set_move_held(action: String, held: bool) -> void:
	_held[action] = held


func is_move_held(action: String) -> bool:
	return _held.get(action, false)


func clear_held() -> void:
	_held.clear()


func _match(event: InputEventKey) -> String:
	for action in _binds:
		var b: Dictionary = _binds[action]
		if event.keycode == b.key \
				and event.ctrl_pressed == b.ctrl \
				and event.shift_pressed == b.shift \
				and event.alt_pressed == b.alt \
				and event.meta_pressed == b.meta:
			return action
	return ""


func _is_count_digit(event: InputEventKey) -> bool:
	return event.keycode >= KEY_0 and event.keycode <= KEY_9 \
			and not event.ctrl_pressed and not event.shift_pressed \
			and not event.alt_pressed and not event.meta_pressed


func _parse(desc: String) -> Dictionary:
	var ctrl := false
	var shift := false
	var alt := false
	var meta := false
	var key := KEY_NONE
	for part in desc.split("+", false):
		var p := part.strip_edges().to_upper()
		match p:
			"CTRL", "CONTROL":
				ctrl = true
			"SHIFT":
				shift = true
			"ALT":
				alt = true
			"META", "CMD", "SUPER":
				meta = true
			_:
				var kc := OS.find_keycode_from_string(p)
				if kc != KEY_NONE:
					key = kc
	if key == KEY_NONE:
		return {}
	return {"key": key, "ctrl": ctrl, "shift": shift, "alt": alt, "meta": meta}
