extends Node
## Enumerates, loads, and plays timer sounds (bundled + system + custom).

signal sounds_changed

const CUSTOM_DIR := "user://sounds"
const DEFAULT_SOUND := "res://assets/sounds/alarm-clock-elapsed.oga"
const BUNDLED := [
	"res://assets/sounds/alarm-clock-elapsed.oga",
	"res://assets/sounds/complete.oga",
	"res://assets/sounds/bell.oga",
]
const SUPPORTED_EXTS := ["oga", "ogg", "wav", "mp3"]

var _player: AudioStreamPlayer


func _ready() -> void:
	_player = AudioStreamPlayer.new()
	add_child(_player)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(CUSTOM_DIR))


func list_sounds() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for p in BUNDLED:
		out.append({"name": _pretty(p.get_file()), "path": p, "category": "Bundled"})
	if OS.has_feature("linux"):
		var home := OS.get_environment("HOME")
		_scan("/usr/share/sounds/freedesktop/stereo", "System", out)
		_scan(home + "/.local/share/sounds/freedesktop/stereo", "System", out)
	elif OS.has_feature("windows"):
		_scan("C:/Windows/Media", "System", out)
	_scan(CUSTOM_DIR, "Custom", out)
	return out


func resolve_selected() -> String:
	var sel := ConfigStore.sound_path
	if sel != "" and FileAccess.file_exists(sel):
		return sel
	return DEFAULT_SOUND


func import_sound(src: String) -> String:
	var dst := CUSTOM_DIR.path_join(src.get_file())
	DirAccess.copy_absolute(ProjectSettings.globalize_path(src), ProjectSettings.globalize_path(dst))
	sounds_changed.emit()
	return dst


func play(path: String) -> bool:
	stop()
	var stream := load_stream(path)
	if stream == null:
		return false
	_player.stream = stream
	_player.play()
	return true


func stop() -> void:
	if _player.playing:
		_player.stop()
	_player.stream = null


func load_stream(path: String) -> AudioStream:
	if path.begins_with("res://"):
		return load(path)
	match path.get_extension().to_lower():
		"oga", "ogg":
			return AudioStreamOggVorbis.load_from_file(path)
		"wav":
			return AudioStreamWAV.load_from_file(path)
		"mp3":
			return AudioStreamMP3.load_from_file(path)
	return null


func _scan(dir_path: String, category: String, out: Array[Dictionary]) -> void:
	var d := DirAccess.open(dir_path)
	if d == null:
		return
	d.list_dir_begin()
	var f := d.get_next()
	while f != "":
		if not d.current_is_dir() and f.get_extension().to_lower() in SUPPORTED_EXTS:
			out.append({"name": _pretty(f), "path": dir_path.path_join(f), "category": category})
		f = d.get_next()
	d.list_dir_end()


func _pretty(fname: String) -> String:
	return fname.get_basename().replace("_", " ").replace("-", " ").capitalize()
