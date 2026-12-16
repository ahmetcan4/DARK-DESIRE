extends CanvasLayer

const SETTINGS_SCENE := preload("res://scenes/ui/SettingsPanel.tscn")

var hp_bar: ProgressBar
var stam_bar: ProgressBar
var eng_bar: ProgressBar
var lbl_char: Label
var lbl_res: Label
var lbl_quest: Label
var lbl_combo: Label
var lbl_prompt: Label
var notif_label: Label
var skill_labels: Array[Label] = []

var boss_box: VBoxContainer
var boss_name_lbl: Label
var boss_hp_bar: ProgressBar
var boss_stag_bar: ProgressBar

var tab_panel: PanelContainer
var tab_content: VBoxContainer
var pause_panel: PanelContainer
var save_load_panel: PanelContainer
var dialogue_panel: PanelContainer
var gameover_panel: PanelContainer
var victory_panel: PanelContainer
var settings_panel: Control
var current_tab: int = 0
var active_npc_id: String = ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_set_gameplay_mouse(true)
	_build_hud()
	_build_tab_menu()
	_build_pause_menu()
	_build_dialogue_panel()
	_build_end_panels()
	_connect_signals()
	_refresh_top_hud()


func _set_gameplay_mouse(capture: bool) -> void:
	if OS.has_feature("headless") or DisplayServer.get_name() == "headless":
		return
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED if capture else Input.MOUSE_MODE_VISIBLE)


func _connect_signals() -> void:
	GameEvents.player_vitals_changed.connect(_on_vitals_changed)
	GameEvents.character_stats_updated.connect(func(_c): _refresh_top_hud())
	GameEvents.active_character_changed.connect(func(_c): _refresh_top_hud())
	GameEvents.combo_updated.connect(_on_combo)
	GameEvents.boss_encounter_started.connect(_on_boss_start)
	GameEvents.boss_vitals_changed.connect(_on_boss_vitals)
	GameEvents.boss_defeated.connect(func(_b): boss_box.visible = false)
	GameEvents.interaction_prompt_changed.connect(func(v: bool, txt: String):
		lbl_prompt.visible = v
		lbl_prompt.text = txt
	)
	GameEvents.damage_dealt.connect(_spawn_floating_damage)
	GameEvents.dialogue_started.connect(_on_dialogue_started)
	GameEvents.notification_pushed.connect(_on_notif)
	GameEvents.quest_updated.connect(func(_q): _refresh_top_hud())
	GameEvents.quest_completed.connect(func(_q): _refresh_top_hud())
	GameEvents.game_over_triggered.connect(func():
		_set_gameplay_mouse(false)
		gameover_panel.visible = true
	)
	GameEvents.victory_triggered.connect(func():
		_set_gameplay_mouse(false)
		victory_panel.visible = true
	)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("character_menu"):
		_toggle_tab_menu()
	elif event.is_action_pressed("pause_menu"):
		if dialogue_panel.visible:
			dialogue_panel.visible = false
			_set_gameplay_mouse(true)
		elif save_load_panel and save_load_panel.visible:
			save_load_panel.visible = false
		elif tab_panel.visible:
			_toggle_tab_menu()
		else:
			_toggle_pause()


func _build_hud() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# Top-left character vitals
	var tl := VBoxContainer.new()
	tl.position = Vector2(28, 22)
	tl.custom_minimum_size = Vector2(360, 120)
	root.add_child(tl)

	lbl_char = Label.new()
	lbl_char.add_theme_font_size_override("font_size", 20)
	tl.add_child(lbl_char)

	hp_bar = _make_bar(tl, Color(0.90, 0.16, 0.30), 22)
	stam_bar = _make_bar(tl, Color(0.25, 0.85, 0.45), 12)
	eng_bar = _make_bar(tl, Color(0.65, 0.25, 0.98), 12)

	lbl_res = Label.new()
	lbl_res.add_theme_font_size_override("font_size", 15)
	tl.add_child(lbl_res)

	# Top-center Boss bar
	boss_box = VBoxContainer.new()
	boss_box.visible = false
	boss_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	boss_box.offset_left = -320
	boss_box.offset_right = 320
	boss_box.offset_top = 24
	root.add_child(boss_box)

	boss_name_lbl = Label.new()
	boss_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_name_lbl.add_theme_font_size_override("font_size", 22)
	boss_box.add_child(boss_name_lbl)
	boss_hp_bar = _make_bar(boss_box, Color(0.85, 0.10, 0.22), 20)
	boss_stag_bar = _make_bar(boss_box, Color(0.95, 0.78, 0.20), 10)

	# Top-right Quest Tracker
	lbl_quest = Label.new()
	lbl_quest.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	lbl_quest.offset_left = -440
	lbl_quest.offset_right = -28
	lbl_quest.offset_top = 22
	lbl_quest.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl_quest.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(lbl_quest)

	# Combo counter
	lbl_combo = Label.new()
	lbl_combo.visible = false
	lbl_combo.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	lbl_combo.offset_left = -260
	lbl_combo.offset_right = -36
	lbl_combo.add_theme_font_size_override("font_size", 32)
	lbl_combo.add_theme_color_override("font_color", Color(1.0, 0.45, 0.65))
	lbl_combo.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	root.add_child(lbl_combo)

	# Interaction prompt
	lbl_prompt = Label.new()
	lbl_prompt.visible = false
	lbl_prompt.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	lbl_prompt.offset_left = -220
	lbl_prompt.offset_right = 220
	lbl_prompt.offset_top = -155
	lbl_prompt.offset_bottom = -120
	lbl_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_prompt.add_theme_font_size_override("font_size", 20)
	root.add_child(lbl_prompt)

	# Bottom Skill Bar + Controls hint
	var bot := VBoxContainer.new()
	bot.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bot.offset_left = -460
	bot.offset_right = 460
	bot.offset_top = -100
	bot.offset_bottom = -14
	root.add_child(bot)

	var sk_row := HBoxContainer.new()
	sk_row.alignment = BoxContainer.ALIGNMENT_CENTER
	sk_row.add_theme_constant_override("separation", 18)
	bot.add_child(sk_row)
	for key in ["[Q]", "[1]", "[2]", "[R]"]:
		var sl := Label.new()
		sl.text = key
		sl.add_theme_font_size_override("font_size", 16)
		sk_row.add_child(sl)
		skill_labels.append(sl)

	var hint := Label.new()
	hint.text = LocalizationManager.t("CONTROLS_HINT")
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", Color(0.85, 0.78, 0.85, 0.8))
	bot.add_child(hint)

	notif_label = Label.new()
	notif_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	notif_label.offset_left = -300
	notif_label.offset_right = 300
	notif_label.offset_top = 110
	notif_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notif_label.add_theme_font_size_override("font_size", 22)
	notif_label.visible = false
	root.add_child(notif_label)


func _make_bar(parent: Control, col: Color, h: int) -> ProgressBar:
	var pb := ProgressBar.new()
	pb.custom_minimum_size = Vector2(0, h)
	pb.show_percentage = false
	var fg := StyleBoxFlat.new()
	fg.bg_color = col
	fg.set_corner_radius_all(4)
	pb.add_theme_stylebox_override("fill", fg)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.12, 0.08, 0.14, 0.85)
	bg.set_corner_radius_all(4)
	pb.add_theme_stylebox_override("background", bg)
	parent.add_child(pb)
	return pb


func _on_vitals_changed(hp: float, max_hp: float, stam: float, max_stam: float, eng: float, max_eng: float) -> void:
	hp_bar.max_value = max_hp
	hp_bar.value = hp
	stam_bar.max_value = max_stam
	stam_bar.value = stam
	eng_bar.max_value = max_eng
	eng_bar.value = eng


func _refresh_top_hud() -> void:
	var cid := GameState.active_character_id
	var cdef: Dictionary = DataRegistry.characters.get(cid, {})
	var cst := GameState.get_char_state(cid)
	lbl_char.text = "%s — Lv.%d (%s)" % [
		LocalizationManager.pick(cdef, "name"),
		int(cst.get("level", 1)),
		LocalizationManager.pick(DataRegistry.areas.get(GameState.current_area_id, {}), "name"),
	]
	lbl_res.text = "%s: %d  |  %s [3]: %d  |  %s: %d" % [
		LocalizationManager.t("GOLD"), GameState.gold,
		LocalizationManager.t("POTIONS"), int(GameState.inventory.get("con_crimson_elixir", 0)),
		LocalizationManager.t("SP"), int(cst.get("sp", 0)),
	]
	var qid := GameState.active_quest_id
	if DataRegistry.quests.has(qid):
		var qdef: Dictionary = DataRegistry.quests[qid]
		var qs: Dictionary = GameState.quest_states.get(qid, {})
		lbl_quest.text = "%s: %s (%d/%d)" % [
			LocalizationManager.t("ACTIVE_QUEST"),
			LocalizationManager.pick(qdef, "title"),
			int(qs.get("kills", 0)),
			int(qdef.get("target_kills", 0)),
		]
	var keys := ["[Q]", "[1]", "[2]"]
	for i in range(3):
		if i < skill_labels.size():
			skill_labels[i].text = "%s %s" % [keys[i], LocalizationManager.pick(cdef["specials"][i], "name")]
	if skill_labels.size() >= 4:
		skill_labels[3].text = "[R] %s" % LocalizationManager.pick(cdef["ultimate"], "name")


func _on_combo(cnt: int, mult: float) -> void:
	lbl_combo.visible = cnt >= 2
	lbl_combo.text = "%d HITS (x%.2f)" % [cnt, mult]


func _on_boss_start(_bid: String, bname: String, mhp: float, mstag: float) -> void:
	boss_box.visible = true
	boss_name_lbl.text = bname
	boss_hp_bar.max_value = mhp
	boss_hp_bar.value = mhp
	boss_stag_bar.max_value = mstag
	boss_stag_bar.value = 0.0


func _on_boss_vitals(hp: float, mhp: float, stag: float, mstag: float, phase: int) -> void:
	boss_box.visible = true
	boss_hp_bar.max_value = mhp
	boss_hp_bar.value = hp
	boss_stag_bar.max_value = mstag
	boss_stag_bar.value = stag
	var base_n := boss_name_lbl.text.split(" [Phase")[0]
	boss_name_lbl.text = "%s [Phase %d]" % [base_n, phase]


func _spawn_floating_damage(wpos: Vector3, amt: int, is_crit: bool, is_player_hit: bool, override_txt: String) -> void:
	if OS.has_feature("headless"):
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null or cam.is_position_behind(wpos):
		return
	var sp := cam.unproject_position(wpos)
	var lbl := Label.new()
	lbl.text = override_txt if override_txt != "" else (("%d!" % amt) if is_crit else str(amt))
	lbl.position = sp
	lbl.add_theme_font_size_override("font_size", 26 if is_crit or override_txt != "" else 18)
	var col := Color(1.0, 0.25, 0.25) if is_player_hit else (Color(1.0, 0.85, 0.25) if is_crit else Color.WHITE)
	lbl.add_theme_color_override("font_color", col)
	add_child(lbl)
	var tw := lbl.create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "position:y", sp.y - 42.0, 0.65)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.65)
	tw.chain().tween_callback(lbl.queue_free)


func _on_notif(title: String, body: String, col: Color) -> void:
	notif_label.text = "%s — %s" % [title, body]
	notif_label.add_theme_color_override("font_color", col)
	notif_label.visible = true
	var tw := notif_label.create_tween()
	tw.tween_interval(2.6)
	tw.tween_callback(func(): notif_label.visible = false)


func _build_tab_menu() -> void:
	tab_panel = PanelContainer.new()
	tab_panel.visible = false
	tab_panel.set_anchors_preset(Control.PRESET_CENTER)
	tab_panel.offset_left = -520
	tab_panel.offset_top = -340
	tab_panel.offset_right = 520
	tab_panel.offset_bottom = 340
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.03, 0.10, 0.96)
	sb.border_color = Color(0.9, 0.2, 0.42, 0.9)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	sb.set_content_margin_all(24)
	tab_panel.add_theme_stylebox_override("panel", sb)
	add_child(tab_panel)

	var main_v := VBoxContainer.new()
	main_v.add_theme_constant_override("separation", 14)
	tab_panel.add_child(main_v)

	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", 8)
	main_v.add_child(nav)

	var tabs := ["TAB_STATUS", "TAB_INVENTORY", "TAB_SKILLS", "TAB_QUESTS", "TAB_MAP", "TAB_AFFINITY"]
	for i in range(tabs.size()):
		var b := Button.new()
		b.text = LocalizationManager.t(tabs[i])
		b.custom_minimum_size = Vector2(145, 38)
		b.pressed.connect(func():
			current_tab = i
			_render_tab_content()
		)
		nav.add_child(b)

	var close_b := Button.new()
	close_b.text = "X"
	close_b.custom_minimum_size = Vector2(44, 38)
	close_b.pressed.connect(_toggle_tab_menu)
	nav.add_child(close_b)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_v.add_child(scroll)

	tab_content = VBoxContainer.new()
	tab_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab_content.add_theme_constant_override("separation", 10)
	scroll.add_child(tab_content)


func _toggle_tab_menu() -> void:
	tab_panel.visible = not tab_panel.visible
	get_tree().paused = tab_panel.visible
	_set_gameplay_mouse(not tab_panel.visible)
	if tab_panel.visible:
		_render_tab_content()


func _render_tab_content() -> void:
	for c in tab_content.get_children():
		c.queue_free()

	var cid := GameState.active_character_id
	var cst := GameState.get_char_state(cid)
	var stats := GameState.get_computed_stats(cid)

	if current_tab == 0: # Status & Heroine Switch
		var lbl := Label.new()
		lbl.text = "%s — Lv.%d | XP: %d/%d\n%s: %d | %s: %d | %s: %d | %s: %d%% | %s: %.1f\nWeapon Tier: +%d" % [
			LocalizationManager.pick(DataRegistry.characters[cid], "name"),
			int(cst["level"]), int(cst["xp"]), GameState.xp_needed_for_level(int(cst["level"])),
			LocalizationManager.t("HP"), int(stats["hp"]),
			LocalizationManager.t("ATK"), int(stats["atk"]),
			LocalizationManager.t("DEF"), int(stats["def"]),
			LocalizationManager.t("CRIT"), int(float(stats["crit"]) * 100),
			LocalizationManager.t("SPD"), float(stats["speed"]),
			int(cst["weapon_tier"]),
		]
		tab_content.add_child(lbl)

		var switch_row := HBoxContainer.new()
		switch_row.add_theme_constant_override("separation", 8)
		tab_content.add_child(switch_row)
		for h_id in DataRegistry.characters.keys():
			var hb := Button.new()
			hb.text = LocalizationManager.pick(DataRegistry.characters[h_id], "name")
			hb.disabled = (h_id == cid)
			hb.pressed.connect(func():
				GameState.set_active_character(h_id)
				_render_tab_content()
			)
			switch_row.add_child(hb)

		var outfit_b := Button.new()
		outfit_b.text = "Toggle Outfit (%s)" % String(cst.get("outfit", "default"))
		outfit_b.pressed.connect(func():
			cst["outfit"] = "alt" if cst["outfit"] == "default" else "default"
			GameEvents.active_character_changed.emit(cid)
			_render_tab_content()
		)
		tab_content.add_child(outfit_b)

		var upg_b := Button.new()
		var need_ore: int = int(GameState.inventory.get("mat_eclipse_ore", 0))
		var cost_g: int = int(cst["weapon_tier"]) * 120
		upg_b.text = "%s Weapon (Tier %d -> %d | 1 Bloodstone [%d] + %d Shards)" % [
			LocalizationManager.t("UPGRADE"), int(cst["weapon_tier"]), int(cst["weapon_tier"]) + 1, need_ore, cost_g
		]
		upg_b.pressed.connect(func():
			if GameState.upgrade_weapon(cid):
				GameEvents.notification_pushed.emit(
					LocalizationManager.t("UPGRADE"),
					"Weapon upgraded to Tier +%d!" % int(GameState.get_char_state(cid)["weapon_tier"]),
					Color(1.0, 0.85, 0.35)
				)
			else:
				GameEvents.notification_pushed.emit(
					LocalizationManager.t("UPGRADE"),
					"Need 1 Eclipse Bloodstone & %d Blood Shards." % cost_g,
					Color(1.0, 0.35, 0.35)
				)
			_render_tab_content()
		)
		tab_content.add_child(upg_b)

	elif current_tab == 1: # Inventory & Equipment
		for item_id in GameState.inventory.keys():
			var qty := int(GameState.inventory[item_id])
			if qty <= 0:
				continue
			var it: Dictionary = DataRegistry.items.get(item_id, {})
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 10)
			tab_content.add_child(row)
			var il := Label.new()
			il.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			il.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			var itype: String = String(it.get("type", ""))
			var delta_txt := ""
			if itype in ["weapon", "armor", "accessory"]:
				var eq_id: String = String(cst.get(itype, ""))
				if eq_id == item_id:
					delta_txt = "  [Currently Equipped]"
				elif eq_id != "" and DataRegistry.items.has(eq_id):
					var eq_it: Dictionary = DataRegistry.items[eq_id]
					var datk: int = int(it.get("atk", 0)) - int(eq_it.get("atk", 0))
					var ddef: int = int(it.get("def", 0)) - int(eq_it.get("def", 0))
					var dhp: int = int(it.get("hp", 0)) - int(eq_it.get("hp", 0))
					delta_txt = "  (Delta: %+d ATK, %+d DEF, %+d HP)" % [datk, ddef, dhp]
				else:
					delta_txt = "  (Delta: +%d ATK, +%d DEF, +%d HP)" % [int(it.get("atk", 0)), int(it.get("def", 0)), int(it.get("hp", 0))]
			il.text = "[%s] %s (x%d) — ATK+%d DEF+%d HP+%d%s" % [
				String(it.get("rarity", "")), LocalizationManager.pick(it, "name"), qty,
				int(it.get("atk", 0)), int(it.get("def", 0)), int(it.get("hp", 0)), delta_txt
			]
			row.add_child(il)
			if itype in ["weapon", "armor", "accessory"]:
				var eq_btn := Button.new()
				var equipped: bool = (cst.get(itype) == item_id)
				eq_btn.text = "Equipped" if equipped else LocalizationManager.t("EQUIP")
				eq_btn.disabled = equipped
				eq_btn.pressed.connect(func():
					GameState.equip_item(item_id, cid)
					_render_tab_content()
				)
				row.add_child(eq_btn)
			elif item_id == "con_crimson_elixir" or item_id == "con_eclipse_draught":
				var use_btn := Button.new()
				use_btn.text = LocalizationManager.t("USE")
				use_btn.pressed.connect(func():
					var p := get_tree().get_first_node_in_group("player") as PlayerController
					if p:
						if item_id == "con_crimson_elixir":
							p.use_healing_potion()
						elif GameState.consume_item("con_eclipse_draught"):
							p.hp = minf(p.max_hp, p.hp + 140.0)
							p.energy = minf(p.max_energy, p.energy + 50.0)
							p._emit_vitals()
					_render_tab_content()
				)
				row.add_child(use_btn)

	elif current_tab == 2: # Skill Tree
		var sp_lbl := Label.new()
		sp_lbl.text = "%s: %d" % [LocalizationManager.t("SP"), int(cst["sp"])]
		tab_content.add_child(sp_lbl)
		for node in DataRegistry.skill_trees.get(cid, []):
			var row := HBoxContainer.new()
			tab_content.add_child(row)
			var unlocked: bool = node["id"] in cst["unlocked_skills"]
			var nl := Label.new()
			nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			nl.text = "%s — %s (Cost: %d SP)" % [LocalizationManager.pick(node, "name"), LocalizationManager.pick(node, "desc"), int(node["cost"])]
			row.add_child(nl)
			var ub := Button.new()
			ub.text = LocalizationManager.t("COMPLETED") if unlocked else LocalizationManager.t("UNLOCK")
			ub.disabled = unlocked
			ub.pressed.connect(func():
				GameState.unlock_skill(node["id"], cid)
				_render_tab_content()
			)
			row.add_child(ub)

	elif current_tab == 3: # Quest Journal
		for qid in DataRegistry.quests.keys():
			var qdef: Dictionary = DataRegistry.quests[qid]
			var qs: Dictionary = GameState.quest_states.get(qid, {})
			var ql := Label.new()
			ql.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			ql.text = "[%s] %s\n%s (%d/%d)" % [
				String(qs.get("status", "locked")).to_upper(),
				LocalizationManager.pick(qdef, "title"),
				LocalizationManager.pick(qdef, "desc"),
				int(qs.get("kills", 0)),
				int(qdef.get("target_kills", 0)),
			]
			tab_content.add_child(ql)

	elif current_tab == 4: # World Map
		for aid in DataRegistry.areas.keys():
			var adef: Dictionary = DataRegistry.areas[aid]
			var unlocked: bool = aid in GameState.unlocked_areas
			var row := HBoxContainer.new()
			tab_content.add_child(row)
			var al := Label.new()
			al.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			al.text = "%s — %s" % [LocalizationManager.pick(adef, "name"), LocalizationManager.pick(adef, "desc")]
			row.add_child(al)
			var tb := Button.new()
			tb.text = LocalizationManager.t("TRAVEL") if unlocked else LocalizationManager.t("LOCKED")
			tb.disabled = not unlocked or (aid == GameState.current_area_id)
			tb.pressed.connect(func():
				_toggle_tab_menu()
				GameEvents.area_change_requested.emit(aid, "default")
			)
			row.add_child(tb)

	elif current_tab == 5: # Affinity & Bonds
		for h_id in DataRegistry.characters.keys():
			var cdef: Dictionary = DataRegistry.characters[h_id]
			var hst := GameState.get_char_state(h_id)
			var row := HBoxContainer.new()
			tab_content.add_child(row)
			var hl := Label.new()
			hl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			hl.text = "%s — Affinity: %d/120 (Romance Tier %d)" % [LocalizationManager.pick(cdef, "name"), int(hst["affinity"]), int(hst["romance_tier"])]
			row.add_child(hl)
			var gb := Button.new()
			gb.text = LocalizationManager.t("GIFT_BTN")
			gb.disabled = int(GameState.inventory.get("mat_crimson_rose", 0)) <= 0
			gb.pressed.connect(func():
				if GameState.consume_item("mat_crimson_rose"):
					GameState.increase_affinity(h_id, 25)
					GameEvents.notification_pushed.emit(
						LocalizationManager.pick(cdef, "name"),
						"Gifted Crimson Rose (+25 Affinity)!",
						Color(1.0, 0.55, 0.78)
					)
					_render_tab_content()
			)
			row.add_child(gb)


func _build_pause_menu() -> void:
	pause_panel = PanelContainer.new()
	pause_panel.visible = false
	pause_panel.set_anchors_preset(Control.PRESET_CENTER)
	pause_panel.offset_left = -240
	pause_panel.offset_top = -260
	pause_panel.offset_right = 240
	pause_panel.offset_bottom = 260
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.03, 0.11, 0.96)
	sb.border_color = Color(0.92, 0.22, 0.42)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	sb.set_content_margin_all(24)
	pause_panel.add_theme_stylebox_override("panel", sb)
	add_child(pause_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	pause_panel.add_child(vb)

	var t := Label.new()
	t.text = LocalizationManager.t("PAUSE_TITLE")
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 28)
	vb.add_child(t)

	for label_key in ["RESUME", "SAVE_GAME", "LOAD_GAME", "RETURN_HUB", "SETTINGS", "MAIN_MENU"]:
		var b := Button.new()
		b.custom_minimum_size = Vector2(0, 42)
		b.text = LocalizationManager.t(label_key)
		b.pressed.connect(func(): _on_pause_action(label_key))
		vb.add_child(b)

	save_load_panel = PanelContainer.new()
	save_load_panel.visible = false
	save_load_panel.set_anchors_preset(Control.PRESET_CENTER)
	save_load_panel.offset_left = -310
	save_load_panel.offset_top = -220
	save_load_panel.offset_right = 310
	save_load_panel.offset_bottom = 220
	save_load_panel.add_theme_stylebox_override("panel", sb)
	add_child(save_load_panel)

	settings_panel = SETTINGS_SCENE.instantiate()
	settings_panel.visible = false
	add_child(settings_panel)


func _toggle_pause() -> void:
	pause_panel.visible = not pause_panel.visible
	if not pause_panel.visible and save_load_panel:
		save_load_panel.visible = false
	get_tree().paused = pause_panel.visible
	_set_gameplay_mouse(not pause_panel.visible)


func _open_save_load_slots(is_save: bool) -> void:
	for c in save_load_panel.get_children():
		c.queue_free()
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	save_load_panel.add_child(vb)

	var hdr := Label.new()
	hdr.text = LocalizationManager.t("SAVE_GAME" if is_save else "LOAD_GAME")
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 24)
	vb.add_child(hdr)

	var target_slots: Array = ["slot_1", "slot_2", "slot_3"] if is_save else SaveManager.SLOTS
	for s in target_slots:
		var sum := SaveManager.get_slot_summary(s)
		var b := Button.new()
		b.custom_minimum_size = Vector2(0, 44)
		var slot_title := String(s).to_upper()
		if sum.is_empty():
			b.text = "%s — %s" % [slot_title, LocalizationManager.t("SLOT_EMPTY")]
			b.disabled = not is_save
		else:
			var cname := LocalizationManager.pick(DataRegistry.characters.get(sum["char_id"], {}), "name")
			b.text = "%s — %s Lv.%d (%s)" % [slot_title, cname, int(sum["level"]), String(sum["area_id"])]
		b.pressed.connect(func():
			AudioManager.play_sfx("ui_click")
			if is_save:
				SaveManager.save_game(s)
				_open_save_load_slots(true)
			elif SaveManager.load_game(s):
				save_load_panel.visible = false
				pause_panel.visible = false
				get_tree().paused = false
				_set_gameplay_mouse(true)
				get_tree().change_scene_to_file("res://scenes/levels/WorldArea.tscn")
		)
		vb.add_child(b)

	var close_b := Button.new()
	close_b.custom_minimum_size = Vector2(0, 40)
	close_b.text = LocalizationManager.t("CLOSE")
	close_b.pressed.connect(func(): save_load_panel.visible = false)
	vb.add_child(close_b)
	save_load_panel.visible = true


func _on_pause_action(key: String) -> void:
	AudioManager.play_sfx("ui_click")
	if key == "RESUME":
		_toggle_pause()
	elif key == "SAVE_GAME":
		_open_save_load_slots(true)
	elif key == "LOAD_GAME":
		_open_save_load_slots(false)
	elif key == "RETURN_HUB":
		_toggle_pause()
		GameEvents.area_change_requested.emit("hub", "default")
	elif key == "SETTINGS":
		settings_panel.visible = true
	elif key == "MAIN_MENU":
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/menus/MainMenu.tscn")


func _build_dialogue_panel() -> void:
	dialogue_panel = PanelContainer.new()
	dialogue_panel.visible = false
	dialogue_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	dialogue_panel.offset_left = -460
	dialogue_panel.offset_right = 460
	dialogue_panel.offset_top = -280
	dialogue_panel.offset_bottom = -32
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.02, 0.10, 0.95)
	sb.border_color = Color(0.95, 0.30, 0.55)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	sb.set_content_margin_all(24)
	dialogue_panel.add_theme_stylebox_override("panel", sb)
	add_child(dialogue_panel)


func _on_dialogue_started(npc_id: String, ddata: Dictionary) -> void:
	active_npc_id = npc_id
	_set_gameplay_mouse(false)
	for c in dialogue_panel.get_children():
		c.queue_free()

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	dialogue_panel.add_child(vb)

	var cdef: Dictionary = DataRegistry.characters[npc_id]
	var hst := GameState.get_char_state(npc_id)
	var name_lbl := Label.new()
	name_lbl.text = "%s — Affinity %d (Tier %d)" % [LocalizationManager.pick(cdef, "name"), int(hst["affinity"]), int(hst["romance_tier"])]
	name_lbl.add_theme_font_size_override("font_size", 22)
	name_lbl.add_theme_color_override("font_color", Color(1.0, 0.45, 0.65))
	vb.add_child(name_lbl)

	var body := Label.new()
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var key := "greeting"
	if int(hst["romance_tier"]) >= 2:
		key = "romance_2"
	elif int(hst["romance_tier"]) >= 1:
		key = "romance_1"
	body.text = LocalizationManager.pick(ddata, key)
	vb.add_child(body)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	vb.add_child(row)

	var flirt_b := Button.new()
	flirt_b.text = LocalizationManager.t("FLIRT_BTN")
	flirt_b.pressed.connect(func():
		GameState.increase_affinity(npc_id, 15)
		_on_dialogue_started(npc_id, ddata)
	)
	row.add_child(flirt_b)

	var switch_b := Button.new()
	switch_b.text = "Play as %s" % LocalizationManager.pick(cdef, "name")
	switch_b.pressed.connect(func():
		GameState.set_active_character(npc_id)
		dialogue_panel.visible = false
		_set_gameplay_mouse(true)
	)
	row.add_child(switch_b)

	var close_b := Button.new()
	close_b.text = LocalizationManager.t("CLOSE")
	close_b.pressed.connect(func():
		dialogue_panel.visible = false
		_set_gameplay_mouse(true)
		GameEvents.dialogue_ended.emit()
	)
	row.add_child(close_b)

	dialogue_panel.visible = true


func _build_end_panels() -> void:
	gameover_panel = _make_end_box(LocalizationManager.t("GAME_OVER"), LocalizationManager.t("RETRY_CHECKPOINT"), func():
		gameover_panel.visible = false
		get_tree().reload_current_scene()
	)
	victory_panel = _make_end_box(LocalizationManager.t("VICTORY_TITLE") + "\n" + LocalizationManager.t("VICTORY_DESC"), LocalizationManager.t("START_NG_PLUS"), func():
		victory_panel.visible = false
		GameState.ng_plus_cycle += 1
		GameEvents.area_change_requested.emit("hub", "default")
	)


func _make_end_box(msg: String, btn_txt: String, cb: Callable) -> PanelContainer:
	var p := PanelContainer.new()
	p.visible = false
	p.set_anchors_preset(Control.PRESET_CENTER)
	p.offset_left = -300
	p.offset_top = -150
	p.offset_right = 300
	p.offset_bottom = 150
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.02, 0.09, 0.96)
	sb.border_color = Color(0.95, 0.25, 0.45)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	sb.set_content_margin_all(28)
	p.add_theme_stylebox_override("panel", sb)
	add_child(p)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 18)
	p.add_child(vb)

	var l := Label.new()
	l.text = msg
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 24)
	vb.add_child(l)

	var b := Button.new()
	b.text = btn_txt
	b.custom_minimum_size = Vector2(0, 48)
	b.pressed.connect(cb)
	vb.add_child(b)
	return p
