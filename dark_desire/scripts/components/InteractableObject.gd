class_name InteractableObject
extends Area3D

@export var kind: String = "portal" # portal | npc | chest | shrine | forge
@export var target_id: String = ""
var opened: bool = false


func _ready() -> void:
	collision_layer = 64
	collision_mask = 0
	var col := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 2.2
	col.shape = sph
	add_child(col)
	_refresh_prompt()


func _refresh_prompt() -> void:
	match kind:
		"portal":
			var adef: Dictionary = DataRegistry.areas.get(target_id, {})
			set_meta("prompt_text", "%s — %s" % [LocalizationManager.t("INTERACT_PORTAL"), LocalizationManager.pick(adef, "name")])
		"npc":
			var cdef: Dictionary = DataRegistry.characters.get(target_id, {})
			set_meta("prompt_text", "%s (%s)" % [LocalizationManager.t("INTERACT_TALK"), LocalizationManager.pick(cdef, "name")])
		"chest":
			set_meta("prompt_text", LocalizationManager.t("INTERACT_CHEST"))
		"shrine":
			set_meta("prompt_text", LocalizationManager.t("INTERACT_SHRINE"))
		"forge":
			set_meta("prompt_text", LocalizationManager.t("INTERACT_FORGE"))


func interact(player: PlayerController) -> void:
	AudioManager.play_sfx("ui_click")
	match kind:
		"portal":
			if target_id in GameState.unlocked_areas:
				GameEvents.area_change_requested.emit(target_id, "default")
			else:
				GameEvents.notification_pushed.emit(LocalizationManager.t("LOCKED"), LocalizationManager.pick(DataRegistry.areas.get(target_id, {}), "name"), Color(1.0, 0.35, 0.35))
		"npc":
			GameEvents.dialogue_started.emit(target_id, DataRegistry.dialogues.get(target_id, {}))
		"chest":
			if opened:
				return
			opened = true
			var loot_pool := ["acc_ruby_choker", "mat_eclipse_ore", "mat_crimson_rose", "con_eclipse_draught"]
			var pick_id: String = loot_pool[randi() % loot_pool.size()]
			GameState.add_item(pick_id, 1)
			GameState.gold += 85
			GameEvents.notification_pushed.emit(
				LocalizationManager.t("INTERACT_CHEST"),
				"+85 %s, +1 %s" % [LocalizationManager.t("GOLD"), LocalizationManager.pick(DataRegistry.items[pick_id], "name")],
				Color(1.0, 0.85, 0.3)
			)
		"shrine":
			player.hp = player.max_hp
			player.stamina = player.max_stamina
			player.energy = player.max_energy
			player._emit_vitals()
			SaveManager.save_game("autosave")
			VfxFactory.spawn_impact_burst(get_parent(), global_position + Vector3(0, 1.2, 0), Color(1.0, 0.35, 0.55), 1.6)
			AudioManager.play_sfx("level_up")
		"forge":
			if GameState.upgrade_weapon():
				var st := GameState.get_char_state()
				GameEvents.notification_pushed.emit("Crimson Forge", "Weapon Tier %d" % int(st["weapon_tier"]), Color(1.0, 0.65, 0.25))
			else:
				GameEvents.notification_pushed.emit("Crimson Forge", "Requires Bloodstone + Blood Shards", Color(1.0, 0.4, 0.4))
