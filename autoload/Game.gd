extends Node

const HOME := "res://scenes/home.tscn"
const LEVELS := "res://scenes/level_select.tscn"
const PLAY := "res://scenes/play.tscn"
const SETTINGS := "res://scenes/settings.tscn"

var settings_return := HOME


func _ready() -> void:
	if OS.has_feature("android") or OS.has_feature("mobile"):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		handle_back()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		handle_back()
		get_viewport().set_input_as_handled()


func go_home() -> void:
	Analytics.flush()
	get_tree().change_scene_to_file(HOME)


func go_levels() -> void:
	get_tree().change_scene_to_file(LEVELS)


func go_play(level_index: int) -> void:
	Save.playing_daily = false
	Save.current_level = level_index
	Save.last_played = level_index
	Save.persist()
	get_tree().change_scene_to_file(PLAY)


func go_daily() -> void:
	Save.playing_daily = true
	Save.persist()
	get_tree().change_scene_to_file(PLAY)


func go_settings(from_path: String) -> void:
	settings_return = from_path
	get_tree().change_scene_to_file(SETTINGS)


func handle_back() -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	if scene.has_method("try_back"):
		scene.try_back()
		return
	var path := scene.scene_file_path
	if path == PLAY:
		go_levels()
	elif path == LEVELS or path == SETTINGS:
		go_home()
	else:
		minimize_or_quit()


func minimize_or_quit() -> void:
	if OS.has_feature("android"):
		var runtime := Engine.get_singleton("AndroidRuntime")
		if runtime != null and runtime.has_method("getActivity"):
			var activity: Variant = runtime.getActivity()
			if activity != null:
				activity.call("moveTaskToBack", true)
				return
	get_tree().quit()
