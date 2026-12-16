extends Control

const CHAR_ORDER := ["kaelen", "seraphina", "isolde", "freya", "lilith"]

var selected_cid: String = "kaelen"
var use_alt_outfit: bool = false
var preview_pivot: Node3D
var info_title: Label
var info_style: Label
var info_bio: Label
var info_stats: Label
var info_skills: Label
var outfit_btn: Button


func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_build_3d_stage()
	_build_ui()
	_select_char("kaelen")


func _process(delta: float) -> void:
	if preview_pivot:
		preview_pivot.rotation.y += delta * 0.55


func _build_3d_stage() -> void:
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
	e.background_color = Color(0.08, 0.03, 0.11)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.45, 0.25, 0.40)
	env.environment = e
	vp.add_child(env)

	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-30, 30, 0)
	light.light_energy = 1.75
	light.light_color = Color(1.0, 0.88, 0.92)
	vp.add_child(light)

	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-22, -145, 0)
	rim.light_energy = 1.4
	rim.light_color = Color(0.95, 0.30, 0.65)
	vp.add_child(rim)

	var stage_fill := OmniLight3D.new()
	stage_fill.position = Vector3(0.8, 1.6, 1.8)
	stage_fill.omni_range = 6.5
	stage_fill.light_energy = 0.9
	stage_fill.light_color = Color(0.75, 0.55, 1.0)
	vp.add_child(stage_fill)

	var cam := Camera3D.new()
	cam.position = Vector3(0.0, 1.25, 2.85)
	vp.add_child(cam)
	cam.look_at(Vector3(0.0, 0.94, 0.0))

	if ResourceLoader.exists("res://assets/environments/pedestal_stage.glb"):
		var ped := (load("res://assets/environments/pedestal_stage.glb") as PackedScene).instantiate()
		vp.add_child(ped)

	preview_pivot = Node3D.new()
	vp.add_child(preview_pivot)


func _build_ui() -> void:
	# Left selector list
	var left := VBoxContainer.new()
	left.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	left.offset_left = 48
	left.offset_top = 64
	left.offset_right = 380
	left.offset_bottom = -64
	left.add_theme_constant_override("separation", 12)
	add_child(left)

	var hdr := Label.new()
	hdr.text = LocalizationManager.t("CHARACTER_SELECT")
	hdr.add_theme_font_size_override("font_size", 34)
	hdr.add_theme_color_override("font_color", Color(1.0, 0.35, 0.55))
	left.add_child(hdr)

	for cid in CHAR_ORDER:
		var cdef: Dictionary = DataRegistry.characters[cid]
		var b := Button.new()
		b.custom_minimum_size = Vector2(0, 62)
		b.text = "%s\n%s" % [LocalizationManager.pick(cdef, "name"), LocalizationManager.pick(cdef, "title")]
		b.pressed.connect(func():
			AudioManager.play_sfx("ui_click")
			_select_char(cid)
		)
		left.add_child(b)

	var back_btn := Button.new()
	back_btn.custom_minimum_size = Vector2(0, 48)
	back_btn.text = LocalizationManager.t("BACK")
	back_btn.pressed.connect(func():
		get_tree().change_scene_to_file("res://scenes/menus/MainMenu.tscn")
	)
	left.add_child(back_btn)

	# Right details card
	var card := PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	card.offset_left = -520
	card.offset_top = 64
	card.offset_right = -48
	card.offset_bottom = -64
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.03, 0.11, 0.88)
	sb.border_color = Color(0.92, 0.24, 0.45, 0.9)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	sb.set_content_margin_all(28)
	card.add_theme_stylebox_override("panel", sb)
	add_child(card)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 12)
	card.add_child(rv)

	info_title = Label.new()
	info_title.add_theme_font_size_override("font_size", 26)
	info_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rv.add_child(info_title)

	info_style = Label.new()
	info_style.add_theme_font_size_override("font_size", 17)
	info_style.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_style.add_theme_color_override("font_color", Color(1.0, 0.72, 0.84))
	rv.add_child(info_style)

	info_bio = Label.new()
	info_bio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rv.add_child(info_bio)

	info_stats = Label.new()
	info_stats.add_theme_font_size_override("font_size", 16)
	info_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rv.add_child(info_stats)

	info_skills = Label.new()
	info_skills.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rv.add_child(info_skills)

	outfit_btn = Button.new()
	outfit_btn.custom_minimum_size = Vector2(0, 44)
	outfit_btn.pressed.connect(func():
		use_alt_outfit = not use_alt_outfit
		_select_char(selected_cid)
	)
	rv.add_child(outfit_btn)

	var start_btn := Button.new()
	start_btn.custom_minimum_size = Vector2(0, 56)
	start_btn.text = LocalizationManager.t("CONFIRM")
	start_btn.add_theme_font_size_override("font_size", 24)
	start_btn.pressed.connect(_on_confirm)
	rv.add_child(start_btn)


func _select_char(cid: String) -> void:
	selected_cid = cid
	var cdef: Dictionary = DataRegistry.characters[cid]
	for ch in preview_pivot.get_children():
		ch.queue_free()
	var mpath := String(cdef["model_alt"] if use_alt_outfit else cdef["model_default"])
	if ResourceLoader.exists(mpath):
		var inst := (load(mpath) as PackedScene).instantiate()
		preview_pivot.add_child(inst)

	info_title.text = "%s (Age %d) — %s" % [LocalizationManager.pick(cdef, "name"), int(cdef["age"]), LocalizationManager.pick(cdef, "title")]
	info_style.text = LocalizationManager.pick(cdef, "style")
	info_bio.text = LocalizationManager.pick(cdef, "bio")
	info_stats.text = "%s: %d  |  %s: %d  |  %s: %d  |  %s: %d%%  |  %s: %.1f" % [
		LocalizationManager.t("HP"), int(cdef["base_hp"]),
		LocalizationManager.t("ATK"), int(cdef["base_atk"]),
		LocalizationManager.t("DEF"), int(cdef["base_def"]),
		LocalizationManager.t("CRIT"), int(float(cdef["base_crit"]) * 100),
		LocalizationManager.t("SPD"), float(cdef["base_speed"]),
	]

	var sk_lines := []
	for sp in cdef["specials"]:
		sk_lines.append("• %s" % LocalizationManager.pick(sp, "name"))
	sk_lines.append("★ ULTIMATE: %s" % LocalizationManager.pick(cdef["ultimate"], "name"))
	info_skills.text = "\n".join(sk_lines)
	outfit_btn.text = LocalizationManager.t("OUTFIT_ALT" if use_alt_outfit else "OUTFIT_DEFAULT")


func _on_confirm() -> void:
	AudioManager.play_sfx("level_up")
	GameState.reset_new_game(selected_cid)
	if use_alt_outfit:
		GameState.roster[selected_cid]["outfit"] = "alt"
	GameState.current_area_id = "hub"
	SaveManager.save_game("autosave")
	get_tree().change_scene_to_file("res://scenes/levels/WorldArea.tscn")
