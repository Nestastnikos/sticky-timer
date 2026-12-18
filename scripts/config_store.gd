extends Node
## Persists last duration and sound choice under user:// (platform-specific app data dir).

const SAVE_PATH := "user://settings.cfg"

var last_duration: int = AppState.DEFAULT_DURATION_MIN
var sound_path: String = ""


func _ready() -> void:
	var cf := ConfigFile.new()
	if cf.load(SAVE_PATH) != OK:
		return
	last_duration = clampi(
		int(cf.get_value("timer", "last_duration", AppState.DEFAULT_DURATION_MIN)),
		AppState.MIN_MINUTES, AppState.MAX_MINUTES)
	sound_path = String(cf.get_value("sound", "path", ""))


func set_last_duration(minutes: int) -> void:
	last_duration = minutes
	_save()


func set_sound_path(path: String) -> void:
	sound_path = path
	_save()


func _save() -> void:
	var cf := ConfigFile.new()
	cf.set_value("timer", "last_duration", last_duration)
	cf.set_value("sound", "path", sound_path)
	cf.save(SAVE_PATH)
