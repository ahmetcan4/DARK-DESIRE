extends Node

var active_character_id: String = "kaelen"
var current_area_id: String = "hub"
var gold: int = 250
var potions: int = 3
var ng_plus_cycle: int = 0
var playtime_seconds: float = 0.0
var boss_rush_stage: int = 0

# Per-character progression: char_id -> {level, xp, sp, outfit, weapon, armor, accessory, weapon_tier, unlocked_skills, affinity}
var roster: Dictionary = {}
# Inventory: item_id -> quantity
var inventory: Dictionary = {}
# Quests: quest_id -> {status: "locked"|"active"|"completed", kills: int, boss_defeated: bool}
var quest_states: Dictionary = {}
var unlocked_areas: Array = ["hub", "dark_city", "training_arena", "boss_rush"]
var defeated_bosses: Array = []
var active_quest_id: String = "mq_01_ashen"


func _ready() -> void:
	reset_new_game("kaelen")


func _process(delta: float) -> void:
	if get_tree().current_scene and get_tree().current_scene.name != "MainMenu":
		playtime_seconds += delta


func reset_new_game(starting_char_id: String = "kaelen") -> void:
	active_character_id = starting_char_id if DataRegistry.characters.has(starting_char_id) else "kaelen"
	current_area_id = "hub"
	gold = 250
	potions = 3
	ng_plus_cycle = 0
	playtime_seconds = 0.0
	boss_rush_stage = 0
	unlocked_areas = ["hub", "dark_city", "training_arena", "boss_rush"]
	defeated_bosses = []

	roster = {}
	for cid in DataRegistry.characters.keys():
		var c: Dictionary = DataRegistry.characters[cid]
		roster[cid] = {
			"level": 1,
			"xp": 0,
			"sp": 2,
			"outfit": "default",
			"weapon": c["default_weapon"],
			"armor": "arm_velvet_corset",
			"accessory": "",
			"weapon_tier": 1,
			"unlocked_skills": [],
			"affinity": 20,
			"romance_tier": 0,
			"alt_outfit_unlocked": false,
		}

	inventory = {
		"wpn_crimson_katana": 1,
		"wpn_shadow_fangs": 1,
		"wpn_astral_scepter": 1,
		"wpn_valkyrie_blade": 1,
		"wpn_void_chakrams": 1,
		"arm_velvet_corset": 1,
		"con_crimson_elixir": 3,
		"mat_crimson_rose": 2,
		"mat_eclipse_ore": 2,
	}

	quest_states = {}
	for qid in DataRegistry.quests.keys():
		var q: Dictionary = DataRegistry.quests[qid]
		var initial_status := "active" if (qid == "mq_01_ashen" or not q["is_main"]) else "locked"
		quest_states[qid] = {
			"status": initial_status,
			"kills": 0,
			"boss_defeated": false,
		}
	active_quest_id = "mq_01_ashen"
	GameEvents.active_character_changed.emit(active_character_id)
	GameEvents.character_stats_updated.emit(active_character_id)


func set_active_character(cid: String) -> void:
	if not DataRegistry.characters.has(cid):
		return
	active_character_id = cid
	GameEvents.active_character_changed.emit(cid)
	GameEvents.character_stats_updated.emit(cid)


func get_char_state(cid: String = "") -> Dictionary:
	if cid == "":
		cid = active_character_id
	return roster.get(cid, {})


func get_computed_stats(cid: String = "") -> Dictionary:
	if cid == "":
		cid = active_character_id
	var base: Dictionary = DataRegistry.characters.get(cid, {})
	var st: Dictionary = get_char_state(cid)
	if base.is_empty() or st.is_empty():
		return {"hp": 100.0, "atk": 20.0, "def": 10.0, "crit": 0.1, "speed": 7.0, "stamina": 100.0, "skill_mult": 1.0}

	var lvl: int = int(st.get("level", 1))
	var max_hp: float = float(base["base_hp"]) + (lvl - 1) * 18.0
	var atk: float = float(base["base_atk"]) + (lvl - 1) * 4.5
	var def_val: float = float(base["base_def"]) + (lvl - 1) * 2.0
	var crit: float = float(base["base_crit"])
	var spd: float = float(base["base_speed"])
	var stam: float = float(base["base_stamina"])
	var skill_mult: float = 1.0

	# Equipment bonuses
	var wpn_tier: int = int(st.get("weapon_tier", 1))
	for slot_key in ["weapon", "armor", "accessory"]:
		var item_id: String = String(st.get(slot_key, ""))
		if item_id != "" and DataRegistry.items.has(item_id):
			var it: Dictionary = DataRegistry.items[item_id]
			var tier_bonus: float = 1.0 + (wpn_tier - 1) * 0.18 if slot_key == "weapon" else 1.0
			atk += float(it.get("atk", 0)) * tier_bonus
			def_val += float(it.get("def", 0))
			max_hp += float(it.get("hp", 0))
			crit += float(it.get("crit", 0.0))
			spd += float(it.get("spd", 0.0))

	# Skill tree bonuses
	var unlocked: Array = st.get("unlocked_skills", [])
	for node in DataRegistry.skill_trees.get(cid, []):
		if node["id"] in unlocked:
			atk += float(node.get("atk", 0))
			max_hp += float(node.get("hp", 0))
			def_val += float(node.get("def", 0))
			crit += float(node.get("crit", 0.0))
			spd += float(node.get("spd", 0.0))
			stam += float(node.get("stamina", 0))
			skill_mult += float(node.get("skill_mult", 0.0))

	# Affinity romantic bond bonus
	var aff: int = int(st.get("affinity", 0))
	if aff >= 60:
		atk += 6.0
		max_hp += 25.0
	if aff >= 100:
		crit += 0.05

	return {
		"hp": max_hp,
		"atk": atk,
		"def": def_val,
		"crit": clampf(crit, 0.05, 0.85),
		"speed": spd,
		"stamina": stam,
		"skill_mult": skill_mult,
	}


func add_xp(amount: int, cid: String = "") -> bool:
	if cid == "":
		cid = active_character_id
	var st: Dictionary = roster[cid]
	st["xp"] = int(st["xp"]) + amount
	var leveled := false
	while int(st["xp"]) >= xp_needed_for_level(int(st["level"])):
		st["xp"] -= xp_needed_for_level(int(st["level"]))
		st["level"] = int(st["level"]) + 1
		st["sp"] = int(st["sp"]) + 1
		leveled = true
	if leveled:
		AudioManager.play_sfx("level_up")
		GameEvents.notification_pushed.emit(
			"%s Lv.%d" % [LocalizationManager.pick(DataRegistry.characters[cid], "name"), st["level"]],
			"+1 %s" % LocalizationManager.t("SP"),
			Color(1.0, 0.82, 0.3)
		)
	GameEvents.character_stats_updated.emit(cid)
	return leveled


func xp_needed_for_level(lvl: int) -> int:
	return 100 + (lvl - 1) * 75


func add_item(item_id: String, qty: int = 1) -> void:
	if item_id == "" or qty <= 0 or not DataRegistry.items.has(item_id):
		return
	inventory[item_id] = maxi(1, int(inventory.get(item_id, 0)) + qty)
	if item_id == "con_crimson_elixir":
		potions = int(inventory[item_id])


func consume_item(item_id: String) -> bool:
	if int(inventory.get(item_id, 0)) <= 0:
		return false
	var remaining: int = int(inventory[item_id]) - 1
	if remaining <= 0:
		inventory.erase(item_id)
	else:
		inventory[item_id] = remaining
	if item_id == "con_crimson_elixir":
		potions = int(inventory.get("con_crimson_elixir", 0))
	return true


func add_gold(amount: int) -> void:
	gold = maxi(0, gold + amount)


func equip_item(item_id: String, cid: String = "") -> bool:
	if cid == "":
		cid = active_character_id
	if not DataRegistry.items.has(item_id) or int(inventory.get(item_id, 0)) <= 0:
		return false
	var it: Dictionary = DataRegistry.items[item_id]
	var slot_type: String = String(it["type"])
	if slot_type not in ["weapon", "armor", "accessory"]:
		return false
	roster[cid][slot_type] = item_id
	GameEvents.character_stats_updated.emit(cid)
	return true


func upgrade_weapon(cid: String = "") -> bool:
	if cid == "":
		cid = active_character_id
	var st: Dictionary = roster[cid]
	var cost_gold := int(st["weapon_tier"]) * 120
	if gold < cost_gold or int(inventory.get("mat_eclipse_ore", 0)) < 1:
		return false
	gold = maxi(0, gold - cost_gold)
	consume_item("mat_eclipse_ore")
	st["weapon_tier"] = int(st["weapon_tier"]) + 1
	GameEvents.character_stats_updated.emit(cid)
	AudioManager.play_sfx("level_up")
	return true


func unlock_skill(skill_id: String, cid: String = "") -> bool:
	if cid == "":
		cid = active_character_id
	var st: Dictionary = roster[cid]
	var unlocked: Array = st["unlocked_skills"]
	if skill_id in unlocked:
		return false
	for node in DataRegistry.skill_trees.get(cid, []):
		if node["id"] == skill_id:
			var req: String = String(node.get("req", ""))
			if req != "" and req not in unlocked:
				return false
			var cost := int(node.get("cost", 1))
			if int(st["sp"]) < cost:
				return false
			st["sp"] = int(st["sp"]) - cost
			unlocked.append(skill_id)
			GameEvents.character_stats_updated.emit(cid)
			AudioManager.play_sfx("level_up")
			return true
	return false


func increase_affinity(cid: String, delta: int) -> void:
	if not roster.has(cid):
		return
	var st: Dictionary = roster[cid]
	st["affinity"] = clampi(int(st["affinity"]) + delta, 0, 120)
	if int(st["affinity"]) >= 60 and int(st["romance_tier"]) < 1:
		st["romance_tier"] = 1
	if int(st["affinity"]) >= 100 and int(st["romance_tier"]) < 2:
		st["romance_tier"] = 2
		st["alt_outfit_unlocked"] = true
	GameEvents.character_stats_updated.emit(cid)


func register_enemy_kill(enemy_id: String, is_elite: bool, is_boss: bool) -> void:
	if is_boss and enemy_id not in defeated_bosses:
		defeated_bosses.append(enemy_id)
		var bdata: Dictionary = DataRegistry.bosses.get(enemy_id, {})
		var unlock_a: String = String(bdata.get("unlock_area", ""))
		if unlock_a != "" and unlock_a not in unlocked_areas:
			unlocked_areas.append(unlock_a)
		var r_item: String = String(bdata.get("reward_item", ""))
		if r_item != "":
			add_item(r_item, 1)

	for qid in quest_states.keys():
		var qs: Dictionary = quest_states[qid]
		if qs["status"] != "active":
			continue
		var qdef: Dictionary = DataRegistry.quests[qid]
		if not is_boss:
			qs["kills"] = int(qs["kills"]) + 1
		if String(qdef.get("target_boss", "")) == enemy_id and is_boss:
			qs["boss_defeated"] = true
		_check_quest_completion(qid)
		GameEvents.quest_updated.emit(qid)


func _check_quest_completion(qid: String) -> void:
	var qs: Dictionary = quest_states[qid]
	var qdef: Dictionary = DataRegistry.quests[qid]
	var kills_ok: bool = int(qs["kills"]) >= int(qdef.get("target_kills", 0))
	var tboss: String = String(qdef.get("target_boss", ""))
	var boss_ok: bool = (tboss == "") or bool(qs["boss_defeated"])
	if kills_ok and boss_ok:
		qs["status"] = "completed"
		add_xp(int(qdef.get("reward_xp", 100)))
		gold += int(qdef.get("reward_gold", 100))
		var r_item: String = String(qdef.get("reward_item", ""))
		if r_item != "":
			add_item(r_item, 1)
		var u_area: String = String(qdef.get("unlock_area", ""))
		if u_area != "" and u_area not in unlocked_areas:
			unlocked_areas.append(u_area)
		var nq: String = String(qdef.get("next_quest", ""))
		if nq != "" and quest_states.has(nq):
			quest_states[nq]["status"] = "active"
			active_quest_id = nq
		GameEvents.quest_completed.emit(qid)
		GameEvents.notification_pushed.emit(
			LocalizationManager.t("COMPLETED"),
			LocalizationManager.pick(qdef, "title"),
			Color(0.45, 0.95, 0.55)
		)


func serialize_state() -> Dictionary:
	return {
		"version": 1,
		"active_character_id": active_character_id,
		"current_area_id": current_area_id,
		"gold": gold,
		"potions": potions,
		"ng_plus_cycle": ng_plus_cycle,
		"playtime_seconds": playtime_seconds,
		"roster": roster.duplicate(true),
		"inventory": inventory.duplicate(true),
		"quest_states": quest_states.duplicate(true),
		"unlocked_areas": unlocked_areas.duplicate(),
		"defeated_bosses": defeated_bosses.duplicate(),
		"active_quest_id": active_quest_id,
	}


func deserialize_state(data: Dictionary) -> bool:
	if data.is_empty() or not data.has("roster"):
		return false
	active_character_id = String(data.get("active_character_id", "kaelen"))
	current_area_id = String(data.get("current_area_id", "hub"))
	gold = maxi(0, int(data.get("gold", 250)))
	ng_plus_cycle = maxi(0, int(data.get("ng_plus_cycle", 0)))
	playtime_seconds = maxf(0.0, float(data.get("playtime_seconds", 0.0)))
	roster = data.get("roster", {}).duplicate(true)
	var raw_inv: Dictionary = data.get("inventory", {}).duplicate(true)
	inventory = {}
	for k in raw_inv.keys():
		var q: int = int(raw_inv[k])
		if q > 0 and DataRegistry.items.has(k):
			inventory[k] = q
	potions = int(inventory.get("con_crimson_elixir", 0))
	quest_states = data.get("quest_states", {}).duplicate(true)
	unlocked_areas = data.get("unlocked_areas", ["hub", "dark_city"]).duplicate()
	defeated_bosses = data.get("defeated_bosses", []).duplicate()
	active_quest_id = String(data.get("active_quest_id", "mq_01_ashen"))
	GameEvents.active_character_changed.emit(active_character_id)
	GameEvents.character_stats_updated.emit(active_character_id)
	return true
