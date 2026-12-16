extends Control

const SETTINGS_SCENE := preload("res://scenes/ui/SettingsPanel.tscn")

var btn_continue: Button
var btn_new: Button
var btn_load: Button
var btn_settings: Button
var btn_lang: Button
var btn_quit: Button
var lbl_subtitle: Label
var load_panel: PanelContainer
var settings_panel: Control
var preview_pivot: Node3D


func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	AudioManager.play_bgm("menu")
	GameEvents.language_changed.connect(_refresh_texts)
	_build_3d_backdrop()
	_build_ui()
	_refresh_texts("")


func _process(delta: float) -> void:
	if preview_pivot:
		preview_pivot.rotation.y += delta * 0.35


func _build_3d_backdrop() -> void:
	var svc := SubViewportContainer.new()
	svc.set_anchors_preset(Control.PRESET_FULL_RECT)
	svc.stretch = true
	add_child(svc)

	var vp := SubViewport.new()
	vp.size = Vector2i(1280, 720)
	vp.own_world_3d = true
	svc.add_child(vp)

	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.06, 0.02, 0.08)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.35, 0.16, 0.28)
	env.environment = e
	vp.add_child(env)

	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-35, 35, 0)
	light.light_energy = 1.65
	light.light_color = Color(1.0, 0.80, 0.86)
	vp.add_child(light)

	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-20, -145, 0)
	rim.light_energy = 1.35
	rim.light_color = Color(0.95, 0.25, 0.55)
	vp.add_child(rim)

	var fill := OmniLight3D.new()
	fill.position = Vector3(-0.6, 1.5, 1.6)
	fill.omni_range = 6.0
	fill.light_energy = 0.85
	fill.light_color = Color(0.85, 0.55, 0.95)
	vp.add_child(fill)

	var cam := Camera3D.new()
	cam.position = Vector3(-0.7, 1.32, 2.75)
	vp.add_child(cam)
	cam.look_at(Vector3(0.32, 0.96, 0.0))

	if ResourceLoader.exists("res://assets/environments/pedestal_stage.glb"):
		var ped := (load("res://assets/environments/pedestal_stage.glb") as PackedScene).instantiate()
		ped.position = Vector3(0.45, 0.0, 0.0)
		vp.add_child(ped)

	preview_pivot = Node3D.new()
	preview_pivot.position = Vector3(0.45, 0.0, 0.0)
	vp.add_child(preview_pivot)
	if ResourceLoader.exists("res://assets/characters/kaelen_default.glb"):
		var m := (load("res://assets/characters/kaelen_default.glb") as PackedScene).instantiate()
		preview_pivot.add_child(m)


func _build_ui() -> void:
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	panel.offset_left = 72
	panel.offset_top = 80
	panel.offset_right = 560
	panel.offset_bottom = -80
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.02, 0.09, 0.84)
	sb.border_color = Color(0.90, 0.18, 0.36, 0.85)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(14)
	sb.set_content_margin_all(36)
	panel.add_theme_stylebox_override("panel", sb)
	add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	panel.add_child(vbox)

	var title := Label.new()
	title.text = "DARK DESIRE"
	title.add_theme_font_size_override("font_size", 54)
	title.add_theme_color_override("font_color", Color(0.98, 0.24, 0.42))
	vbox.add_child(title)

	lbl_subtitle = Label.new()
	lbl_subtitle.add_theme_font_size_override("font_size", 20)
	lbl_subtitle.add_theme_color_override("font_color", Color(0.88, 0.78, 0.86))
	vbox.add_child(lbl_subtitle)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 24)
	vbox.add_child(spacer)

	btn_continue = _make_btn(vbox, _on_continue)
	btn_new = _make_btn(vbox, _on_new_game)
	btn_load = _make_btn(vbox, _on_open_load)
	btn_settings = _make_btn(vbox, _on_settings)
	btn_lang = _make_btn(vbox, _on_toggle_lang)
	btn_quit = _make_btn(vbox, _on_quit)

	settings_panel = SETTINGS_SCENE.instantiate()
	settings_panel.visible = false
	add_child(settings_panel)

	_build_load_panel()


func _make_btn(parent: Control, cb: Callable) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, 52)
	b.add_theme_font_size_override("font_size", 22)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


func _build_load_panel() -> void:
	load_panel = PanelContainer.new()
	load_panel.visible = false
	load_panel.set_anchors_preset(Control.PRESET_CENTER)
	load_panel.offset_left = -260
	load_panel.offset_top = -180
	load_panel.offset_right = 260
	load_panel.offset_bottom = 180
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.04, 0.12, 0.96)
	sb.border_color = Color(0.9, 0.2, 0.4)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(24)
	load_panel.add_theme_stylebox_override("panel", sb)
	add_child(load_panel)


func _refresh_texts(_lang: String) -> void:
	lbl_subtitle.text = LocalizationManager.t("GAME_SUBTITLE")
	btn_continue.text = LocalizationManager.t("CONTINUE")
	btn_continue.disabled = not SaveManager.has_any_save()
	btn_new.text = LocalizationManager.t("NEW_GAME")
	btn_load.text = LocalizationManager.t("LOAD_GAME")
	btn_settings.text = LocalizationManager.t("SETTINGS")
	btn_lang.text = "Language: English / Turkce"
	btn_quit.text = LocalizationManager.t("QUIT")


func _on_continue() -> void:
	AudioManager.play_sfx("ui_click")
	var slot := SaveManager.get_latest_slot()
	if slot != "" and SaveManager.load_game(slot):
		get_tree().change_scene_to_file("res://scenes/levels/WorldArea.tscn")


func _on_new_game() -> void:
	AudioManager.play_sfx("ui_click")
	get_tree().change_scene_to_file("res://scenes/menus/CharacterSelect.tscn")


func _on_open_load() -> void:
	AudioManager.play_sfx("ui_click")
	for c in load_panel.get_children():
		c.queue_free()
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	load_panel.add_child(vb)

	var lbl := Label.new()
	lbl.text = LocalizationManager.t("LOAD_GAME")
	lbl.add_theme_font_size_override("font_size", 24)
	vb.add_child(lbl)

	for s in SaveManager.SLOTS:
		var sum := SaveManager.get_slot_summary(s)
		var b := Button.new()
		b.custom_minimum_size = Vector2(0, 44)
		if sum.is_empty():
			b.text = "%s — %s" % [s.to_upper(), LocalizationManager.t("SLOT_EMPTY")]
			b.disabled = true
		else:
			var cname := LocalizationManager.pick(DataRegistry.characters.get(sum["char_id"], {}), "name")
			b.text = "%s — %s Lv.%d (%s)" % [s.to_upper(), cname, sum["level"], sum["area_id"]]
			b.pressed.connect(func():
				if SaveManager.load_game(s):
					get_tree().change_scene_to_file("res://scenes/levels/WorldArea.tscn")
			)
		vb.add_child(b)

	var close_b := Button.new()
	close_b.text = LocalizationManager.t("CLOSE")
	close_b.pressed.connect(func(): load_panel.visible = false)
	vb.add_child(close_b)
	load_panel.visible = true


func _on_settings() -> void:
	AudioManager.play_sfx("ui_click")
	settings_panel.visible = true


func _on_toggle_lang() -> void:
	AudioManager.play_sfx("ui_click")
	var next := "tr" if LocalizationManager.current_lang == "en" else "en"
	SettingsManager.language = next
	SettingsManager.apply_settings()
	SettingsManager.save_settings()


func _on_quit() -> void:
	get_tree().quit()
