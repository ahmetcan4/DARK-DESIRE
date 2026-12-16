extends Node

const SETTINGS_PATH := "user://settings.cfg"

var graphics_preset: int = 1 # 0=Low, 1=Medium, 2=High
var resolution_index: int = 2 # 0=1280x720, 1=1600x900, 2=1920x1080
var fullscreen: bool = false
var vsync: bool = true
var fps_limit: int = 60 # 0=Unlimited, 30, 60, 120
var shadow_quality: int = 1 # 0=Low, 1=Medium, 2=High
var effects_quality: int = 1 # 0=Low, 1=Medium, 2=High
var texture_quality: int = 1 # 0=Low, 1=Medium, 2=High
var master_volume: float = 0.85
var bgm_volume: float = 0.70
var sfx_volume: float = 0.85
var language: String = "en"
var mouse_sensitivity: float = 0.22

const RESOLUTIONS := [
	Vector2i(1280, 720),
	Vector2i(1600, 900),
	Vector2i(1920, 1080),
]


func _ready() -> void:
	load_settings()
	apply_settings()


func apply_preset(preset_idx: int) -> void:
	graphics_preset = clampi(preset_idx, 0, 2)
	if graphics_preset == 0:
		shadow_quality = 0
		effects_quality = 0
		texture_quality = 0
		fps_limit = 30
	elif graphics_preset == 1:
		shadow_quality = 1
		effects_quality = 1
		texture_quality = 1
		fps_limit = 60
	else:
		shadow_quality = 2
		effects_quality = 2
		texture_quality = 2
		fps_limit = 60
	apply_settings()


func apply_settings() -> void:
	LocalizationManager.set_language(language)
	Engine.max_fps = fps_limit

	if not OS.has_feature("headless") and DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)
		if fullscreen:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		else:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			var res: Vector2i = RESOLUTIONS[clampi(resolution_index, 0, RESOLUTIONS.size() - 1)]
			DisplayServer.window_set_size(res)

	var vp := get_viewport()
	if vp:
		vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][clampi(graphics_preset, 0, 2)]
		var shadow_res: int = [1024, 2048, 4096][clampi(shadow_quality, 0, 2)]
		RenderingServer.directional_shadow_atlas_set_size(shadow_res, true)

	var master_idx := AudioServer.get_bus_index("Master")
	if master_idx >= 0:
		AudioServer.set_bus_volume_db(master_idx, linear_to_db(maxf(master_volume, 0.001)))

	GameEvents.settings_applied.emit()


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("video", "graphics_preset", graphics_preset)
	cfg.set_value("video", "resolution_index", resolution_index)
	cfg.set_value("video", "fullscreen", fullscreen)
	cfg.set_value("video", "vsync", vsync)
	cfg.set_value("video", "fps_limit", fps_limit)
	cfg.set_value("video", "shadow_quality", shadow_quality)
	cfg.set_value("video", "effects_quality", effects_quality)
	cfg.set_value("video", "texture_quality", texture_quality)
	cfg.set_value("audio", "master_volume", master_volume)
	cfg.set_value("audio", "bgm_volume", bgm_volume)
	cfg.set_value("audio", "sfx_volume", sfx_volume)
	cfg.set_value("gameplay", "language", language)
	cfg.set_value("gameplay", "mouse_sensitivity", mouse_sensitivity)
	cfg.save(SETTINGS_PATH)


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	graphics_preset = int(cfg.get_value("video", "graphics_preset", 1))
	resolution_index = int(cfg.get_value("video", "resolution_index", 2))
	fullscreen = bool(cfg.get_value("video", "fullscreen", false))
	vsync = bool(cfg.get_value("video", "vsync", true))
	fps_limit = int(cfg.get_value("video", "fps_limit", 60))
	shadow_quality = int(cfg.get_value("video", "shadow_quality", 1))
	effects_quality = int(cfg.get_value("video", "effects_quality", 1))
	texture_quality = int(cfg.get_value("video", "texture_quality", 1))
	master_volume = float(cfg.get_value("audio", "master_volume", 0.85))
	bgm_volume = float(cfg.get_value("audio", "bgm_volume", 0.70))
	sfx_volume = float(cfg.get_value("audio", "sfx_volume", 0.85))
	language = String(cfg.get_value("gameplay", "language", "en"))
	mouse_sensitivity = float(cfg.get_value("gameplay", "mouse_sensitivity", 0.22))
