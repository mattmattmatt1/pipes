extends Node

const ROTATE := preload("res://assets/sfx/rotate.wav")
const TAP := preload("res://assets/sfx/tap.wav")
const FILL := preload("res://assets/sfx/fill.wav")
const WIN := preload("res://assets/sfx/win.wav")
const HINT := preload("res://assets/sfx/hint.wav")
const STAR := preload("res://assets/sfx/star.wav")
const FAIL := preload("res://assets/sfx/fail.wav")
const MUSIC := preload("res://assets/sfx/music.wav")

var _music: AudioStreamPlayer
var _pool: Array[AudioStreamPlayer] = []


func _ready() -> void:
	_music = AudioStreamPlayer.new()
	if MUSIC is AudioStreamWAV:
		var wav := MUSIC as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		var bytes_per_frame := 2 if wav.format == AudioStreamWAV.FORMAT_16_BITS else 1
		if wav.stereo:
			bytes_per_frame *= 2
		if wav.data.size() > 0:
			wav.loop_end = int(wav.data.size() / bytes_per_frame)
	_music.stream = MUSIC
	_music.volume_db = -14.0
	add_child(_music)
	for i in 6:
		var p := AudioStreamPlayer.new()
		p.volume_db = -6.0
		add_child(p)
		_pool.append(p)
	_sync_music()


func _sync_music() -> void:
	if Save.music:
		if not _music.playing:
			_music.play()
	else:
		_music.stop()


func set_music_enabled(on: bool) -> void:
	Save.music = on
	Save.persist()
	_sync_music()


func play(kind: String) -> void:
	if not Save.sfx:
		return
	var stream: AudioStream
	match kind:
		"rotate":
			stream = ROTATE
		"tap":
			stream = TAP
		"fill":
			stream = FILL
		"win":
			stream = WIN
		"hint":
			stream = HINT
		"star":
			stream = STAR
		"fail":
			stream = FAIL
		_:
			return
	for p in _pool:
		if not p.playing:
			p.stream = stream
			p.play()
			return
	_pool[0].stream = stream
	_pool[0].play()
