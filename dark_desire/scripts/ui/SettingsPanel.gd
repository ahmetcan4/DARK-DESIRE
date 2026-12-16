extends PanelContainer

signal closed()

var preset_opt: OptionButton
var res_opt: OptionButton
var full_chk: CheckBox
var vsync_chk: CheckBox
var fps_opt: OptionButton
var shadow_opt: OptionButton
var eff_opt: OptionButton
var lang_opt: OptionButton
var master_sl: HSlider
var bgm_sl: HSlider
var sfx_sl: HSlider


func _ready() -> void:
	_build_ui()
	_sync_from_manager()


func _build_ui() -> void:
	custom_minimum_size = Vector2(680, 560)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.04, 0.11, 0.96)
	style.border_color = Color(0.85, 0.20, 0.38, 0.9)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(24)
	add_theme_stylebox_override("panel", style)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	add_child(vbox)

	var title := Label.new()
	title.text = LocalizationManager.t("SETTINGS")
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.90))
	vbox.add_child(title)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 10)
	vbox.add_child(grid)

	preset_opt = _add_opt(grid, LocalizationManager.t("PRESET"), [LocalizationManager.t("QUALITY_LOW"), LocalizationManager.t("QUALITY_MEDIUM"), LocalizationManager.t("QUALITY_HIGH")])
	preset_opt.item_selected.connect(func(idx: int):
		SettingsManager.apply_preset(idx)
		_sync_from_manager()
	)

	res_opt = _add_opt(grid, LocalizationManager.t("RESOLUTION"), ["1280x720", "1600x900", "1920x1080"])
	full_chk = _add_check(grid, LocalizationManager.t("FULLSCREEN"))
	vsync_chk = _add_check(grid, LocalizationManager.t("VSYNC"))
	fps_opt = _add_opt(grid, LocalizationManager.t("FPS_LIMIT"), ["30", "60", "120", "Unlimited"])
	shadow_opt = _add_opt(grid, LocalizationManager.t("SHADOWS"), ["Low", "Medium", "High"])
	eff_opt = _add_opt(grid, LocalizationManager.t("EFFECTS"), ["Low", "Medium", "High"])
	lang_opt = _add_opt(grid, LocalizationManager.t("LANGUAGE"), ["English", "Turkce"])

	master_sl = _add_slider(grid, LocalizationManager.t("MASTER_VOL"))
	bgm_sl = _add_slider(grid, LocalizationManager.t("BGM_VOL"))
	sfx_sl = _add_slider(grid, LocalizationManager.t("SFX_VOL"))

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 16)
	vbox.add_child(row)

	var apply_btn := Button.new()
	apply_btn.text = LocalizationManager.t("CONFIRM")
	apply_btn.custom_minimum_size = Vector2(140, 42)
	apply_btn.pressed.connect(_on_apply)
	row.add_child(apply_btn)

	var close_btn := Button.new()
	close_btn.text = LocalizationManager.t("CLOSE")
	close_btn.custom_minimum_size = Vector2(140, 42)
	close_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click")
		visible = false
		closed.emit()
	)
	row.add_child(close_btn)


func _add_opt(grid: GridContainer, label_txt: String, items: Array) -> OptionButton:
	var lbl := Label.new()
	lbl.text = label_txt
	grid.add_child(lbl)
	var opt := OptionButton.new()
	opt.custom_minimum_size = Vector2(260, 34)
	for it in items:
		opt.add_item(String(it))
	grid.add_child(opt)
	return opt


func _add_check(grid: GridContainer, label_txt: String) -> CheckBox:
	var lbl := Label.new()
	lbl.text = label_txt
	grid.add_child(lbl)
	var chk := CheckBox.new()
	grid.add_child(chk)
	return chk


func _add_slider(grid: GridContainer, label_txt: String) -> HSlider:
	var lbl := Label.new()
	lbl.text = label_txt
	grid.add_child(lbl)
	var sl := HSlider.new()
	sl.min_value = 0.0
	sl.max_value = 1.0
	sl.step = 0.05
	sl.custom_minimum_size = Vector2(260, 28)
	grid.add_child(sl)
	return sl


func _sync_from_manager() -> void:
	preset_opt.selected = SettingsManager.graphics_preset
	res_opt.selected = SettingsManager.resolution_index
	full_chk.button_pressed = SettingsManager.fullscreen
	vsync_chk.button_pressed = SettingsManager.vsync
	var fps_vals := [30, 60, 120, 0]
	var fidx := fps_vals.find(SettingsManager.fps_limit)
	fps_opt.selected = fidx if fidx >= 0 else 1
	shadow_opt.selected = SettingsManager.shadow_quality
	eff_opt.selected = SettingsManager.effects_quality
	lang_opt.selected = 1 if SettingsManager.language == "tr" else 0
	master_sl.value = SettingsManager.master_volume
	bgm_sl.value = SettingsManager.bgm_volume
	sfx_sl.value = SettingsManager.sfx_volume


func _on_apply() -> void:
	AudioManager.play_sfx("ui_click")
	SettingsManager.graphics_preset = preset_opt.selected
	SettingsManager.resolution_index = res_opt.selected
	SettingsManager.fullscreen = full_chk.button_pressed
	SettingsManager.vsync = vsync_chk.button_pressed
	SettingsManager.fps_limit = [30, 60, 120, 0][fps_opt.selected]
	SettingsManager.shadow_quality = shadow_opt.selected
	SettingsManager.effects_quality = eff_opt.selected
	SettingsManager.language = "tr" if lang_opt.selected == 1 else "en"
	SettingsManager.master_volume = master_sl.value
	SettingsManager.bgm_volume = bgm_sl.value
	SettingsManager.sfx_volume = sfx_sl.value
	SettingsManager.apply_settings()
	SettingsManager.save_settings()
