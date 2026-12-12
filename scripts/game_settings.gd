extends Node
## Globalne ustawienia gry: tryb okna / pelny ekran i glosnosc.
## Zapisywane do user://settings.cfg. F11 przelacza pelny ekran w kazdej scenie.

const CONFIG_PATH := "user://settings.cfg"

var fullscreen: bool = false
var master_volume: float = 0.8


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_settings()
	_apply_display()
	_apply_audio()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F11:
		toggle_fullscreen()
		get_viewport().set_input_as_handled()


func toggle_fullscreen() -> void:
	set_fullscreen(not fullscreen)


func set_fullscreen(value: bool) -> void:
	fullscreen = value
	_apply_display()
	_save_settings()


func set_master_volume(value: float) -> void:
	master_volume = clampf(value, 0.0, 1.0)
	_apply_audio()
	_save_settings()


func _apply_display() -> void:
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != mode:
		DisplayServer.window_set_mode(mode)


func _apply_audio() -> void:
	var bus := AudioServer.get_bus_index("Master")
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(master_volume, 0.0001)))
	AudioServer.set_bus_mute(bus, master_volume <= 0.001)


func _load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(CONFIG_PATH) != OK:
		return
	fullscreen = bool(cfg.get_value("display", "fullscreen", false))
	master_volume = clampf(float(cfg.get_value("audio", "master", 0.8)), 0.0, 1.0)


func _save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("display", "fullscreen", fullscreen)
	cfg.set_value("audio", "master", master_volume)
	cfg.save(CONFIG_PATH)
