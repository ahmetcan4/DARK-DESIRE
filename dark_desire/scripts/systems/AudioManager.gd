extends Node

var bgm_player: AudioStreamPlayer
var sfx_pool: Array[AudioStreamPlayer] = []
var current_bgm_key: String = ""
var sfx_cache: Dictionary = {}
var bgm_cache: Dictionary = {}

const BGM_PATHS := {
	"menu": "res://assets/audio/bgm/bgm_menu.wav",
	"hub": "res://assets/audio/bgm/bgm_hub.wav",
	"explore": "res://assets/audio/bgm/bgm_explore.wav",
	"combat": "res://assets/audio/bgm/bgm_combat.wav",
	"boss": "res://assets/audio/bgm/bgm_boss.wav",
}

const SFX_PATHS := {
	"slash_light": "res://assets/audio/sfx/slash_light.wav",
	"slash_heavy": "res://assets/audio/sfx/slash_heavy.wav",
	"hit_impact": "res://assets/audio/sfx/hit_impact.wav",
	"parry_clang": "res://assets/audio/sfx/parry_clang.wav",
	"dodge_whoosh": "res://assets/audio/sfx/dodge_whoosh.wav",
	"magic_cast": "res://assets/audio/sfx/magic_cast.wav",
	"ultimate_burst": "res://assets/audio/sfx/ultimate_burst.wav",
	"ui_click": "res://assets/audio/sfx/ui_click.wav",
	"level_up": "res://assets/audio/sfx/level_up.wav",
	"enemy_death": "res://assets/audio/sfx/enemy_death.wav",
}


func _ready() -> void:
	bgm_player = AudioStreamPlayer.new()
	add_child(bgm_player)
	for i in range(8):
		var p := AudioStreamPlayer.new()
		add_child(p)
		sfx_pool.append(p)
	GameEvents.settings_applied.connect(_update_volumes)
	_update_volumes()


func _update_volumes() -> void:
	if bgm_player:
		bgm_player.volume_db = linear_to_db(maxf(SettingsManager.bgm_volume, 0.001))


func play_bgm(key: String) -> void:
	if OS.has_feature("headless") or DisplayServer.get_name() == "headless":
		current_bgm_key = key
		return
	if current_bgm_key == key and bgm_player.playing:
		return
	current_bgm_key = key
	if not BGM_PATHS.has(key):
		return
	var stream: AudioStream = bgm_cache.get(key)
	if stream == null and ResourceLoader.exists(BGM_PATHS[key]):
		stream = load(BGM_PATHS[key])
		if stream is AudioStreamWAV:
			(stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
		bgm_cache[key] = stream
	if stream:
		bgm_player.stream = stream
		_update_volumes()
		bgm_player.play()


func play_sfx(key: String, pitch_jitter: float = 0.08) -> void:
	if OS.has_feature("headless") or DisplayServer.get_name() == "headless":
		return
	if not SFX_PATHS.has(key):
		return
	var stream: AudioStream = sfx_cache.get(key)
	if stream == null and ResourceLoader.exists(SFX_PATHS[key]):
		stream = load(SFX_PATHS[key])
		sfx_cache[key] = stream
	if stream == null:
		return
	for p in sfx_pool:
		if not p.playing:
			p.stream = stream
			p.volume_db = linear_to_db(maxf(SettingsManager.sfx_volume, 0.001))
			p.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
			p.play()
			return
