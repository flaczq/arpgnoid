extends Node

var _music_player: AudioStreamPlayer
var _sfx_player: AudioStreamPlayer

var _sfx := {
	"hit": preload("res://assets/audio/hit.wav"),
	"destroy": preload("res://assets/audio/destroy.wav"),
	"pickup": preload("res://assets/audio/pickup.wav"),
	"hurt": preload("res://assets/audio/hurt.wav"),
	"level_up": preload("res://assets/audio/level_up.wav"),
}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_music_player = AudioStreamPlayer.new()
	_music_player.stream = preload("res://assets/audio/music.wav")
	_music_player.volume_db = -10.0
	_music_player.finished.connect(func(): _music_player.play())
	add_child(_music_player)
	_music_player.play()

	_sfx_player = AudioStreamPlayer.new()
	_sfx_player.volume_db = -4.0
	add_child(_sfx_player)


func play_sfx(sfx_name: String) -> void:
	if _sfx.has(sfx_name):
		_sfx_player.stream = _sfx[sfx_name]
		_sfx_player.play()
