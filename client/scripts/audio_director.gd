extends Node
## Original music and sound director (assets/khiyar/MUSIC-DIRECTION.md).
## Every stream is synthesised from scratch by scripts/gen_music.py into
## res://assets/audio/*.wav — no samples, nothing from Rise of Kingdoms.
##
## MUSIC-DIRECTION.md mapping:
##   menu   -> royal hall: lute, strings pad, soft bell          (music_menu.wav, 24 s loop)
##   city   -> oud / ney / daf calm royal court loop             (music_city.wav, 90 s loop)
##   map    -> soft drums + epic strings + wind & birds          (music_map.wav, 48 s loop)
##   battle -> war drums, trumpet, fast strings, skill peak      (music_battle.wav, 32 s loop)
##   victory-> trumpet fanfare + fireworks + coin rain           (victory.wav)
##   defeat -> low drum + falling strings + short silence        (defeat.wav)
##   sfx    -> click / panel open-close / coin / drum / trumpet / lute / bell / skill

signal state_changed

const AUDIO_DIR := "res://assets/audio/"
const TRACK_FILES := {
	"menu": "music_menu.wav",
	"city": "music_city.wav",
	"map": "music_map.wav",
	"battle": "music_battle.wav",
}
const TRACK_TITLES := {
	"menu": "Royal hall — lute, strings, bell",
	"city": "Royal court — oud, ney, daf",
	"map": "Kingdom — soft drums, epic strings, wind & birds",
	"battle": "Battle — war drums, trumpet, fast strings",
	"victory": "Victory — trumpet, fireworks, coin rain",
	"defeat": "Defeat — low drum",
}
const SFX_FILES := {
	"click": "sfx_click.wav",
	"panel_open": "sfx_panel_open.wav",
	"panel_close": "sfx_panel_close.wav",
	"coin": "sfx_coin.wav",
	"drum": "sfx_drum.wav",
	"trumpet": "sfx_trumpet.wav",
	"lute": "sfx_lute.wav",
	"bell": "sfx_bell.wav",
	"skill": "sfx_skill.wav",
}
const STINGER_FILES := {
	"victory": "victory.wav",
	"defeat": "defeat.wav",
}

var music_enabled: bool = true
var sound_enabled: bool = true
var music_volume: float = 0.50
var sfx_volume: float = 0.80
var scene: String = ""
var playing_track: String = ""
var sfx_played: int = 0

var _music_player: AudioStreamPlayer
var _stinger_player: AudioStreamPlayer
var _sfx_players: Array = []
var _sfx_next: int = 0
var _cache: Dictionary = {}
var _ready_done: bool = false


func _ready() -> void:
	_setup()
	if scene != "":
		_apply_scene(scene, true)


func _setup() -> void:
	if _ready_done:
		return
	_ready_done = true
	_music_player = AudioStreamPlayer.new()
	_music_player.name = "MusicPlayer"
	_music_player.bus = "Master"
	add_child(_music_player)
	_stinger_player = AudioStreamPlayer.new()
	_stinger_player.name = "StingerPlayer"
	add_child(_stinger_player)
	for i in 6:
		var p := AudioStreamPlayer.new()
		p.name = "SfxPlayer%d" % i
		add_child(p)
		_sfx_players.append(p)


func _load_stream(file: String, loop: bool) -> AudioStream:
	if _cache.has(file):
		return _cache[file]
	var path := AUDIO_DIR + file
	if not ResourceLoader.exists(path):
		_cache[file] = null
		return null
	var st = load(path)
	if st is AudioStreamWAV and loop:
		var w := st as AudioStreamWAV
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = int(round(w.get_length() * w.mix_rate))
	_cache[file] = st
	return st


## Switch the background scene music (menu / city / map / battle).
func set_scene(name: String, force: bool = false) -> void:
	if not force and name == scene and playing_track != "":
		return
	scene = name
	_apply_scene(name, force)


func _apply_scene(name: String, force: bool) -> void:
	_setup()
	if not TRACK_FILES.has(name):
		return
	if not music_enabled:
		_music_player.stop()
		playing_track = name
		emit_signal("state_changed")
		return
	if not force and playing_track == name and _music_player.playing:
		return
	var st := _load_stream(str(TRACK_FILES[name]), true)
	playing_track = name
	if st == null:
		emit_signal("state_changed")
		return
	if _music_player.stream != st or not _music_player.playing:
		_music_player.stream = st
		_music_player.volume_db = linear_to_db(maxf(0.01, music_volume))
		_music_player.play()
	emit_signal("state_changed")


func set_music_enabled(on: bool) -> void:
	music_enabled = on
	if on:
		var want := scene
		playing_track = ""
		_apply_scene(want, true)
	else:
		_setup()
		_music_player.stop()
	emit_signal("state_changed")


func set_sound_enabled(on: bool) -> void:
	sound_enabled = on
	emit_signal("state_changed")


func toggle_music() -> bool:
	set_music_enabled(not music_enabled)
	return music_enabled


func toggle_sound() -> bool:
	set_sound_enabled(not sound_enabled)
	return sound_enabled


## Short UI / battle sound.  Cheap: 6 round-robin players, streams cached.
func sfx(name: String, vol_db: float = 0.0) -> void:
	if not sound_enabled:
		return
	if not SFX_FILES.has(name):
		return
	_setup()
	var st := _load_stream(str(SFX_FILES[name]), false)
	if st == null:
		return
	var p: AudioStreamPlayer = _sfx_players[_sfx_next % _sfx_players.size()]
	_sfx_next += 1
	p.stream = st
	p.volume_db = linear_to_db(maxf(0.01, sfx_volume)) + vol_db
	p.play()
	sfx_played += 1


## Victory fanfare + fireworks + coin rain, or the low defeat drum.
func play_stinger(name: String) -> void:
	if not sound_enabled:
		return
	if not STINGER_FILES.has(name):
		return
	_setup()
	var st := _load_stream(str(STINGER_FILES[name]), false)
	if st == null:
		return
	_stinger_player.stream = st
	_stinger_player.volume_db = linear_to_db(maxf(0.01, sfx_volume))
	_stinger_player.play()


func music_state_text() -> String:
	if not music_enabled:
		return "off"
	return "on · " + str(TRACK_TITLES.get(playing_track if playing_track != "" else scene, ""))
