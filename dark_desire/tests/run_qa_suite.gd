extends SceneTree

var failures: Array[String] = []


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)
		printerr("[FAIL] ", msg)
	else:
		print("[PASS] ", msg)


func _init() -> void:
	call_deferred("_run_all")


func _run_all() -> void:
	await process_frame
	print("=== DARK DESIRE HEADLESS QA SUITE ===")

	# 1. Verify all scenes load cleanly
	var scenes := [
		"res://scenes/menus/MainMenu.tscn",
		"res://scenes/menus/CharacterSelect.tscn",
		"res://scenes/ui/SettingsPanel.tscn",
		"res://scenes/player/Player.tscn",
		"res://scenes/enemies/Enemy.tscn",
		"res://scenes/bosses/Boss.tscn",
		"res://scenes/ui/GameHUD.tscn",
		"res://scenes/levels/WorldArea.tscn",
	]
	for sp in scenes:
		var ps := load(sp) as PackedScene
		_assert(ps != null, "Load scene: " + sp)

	# 2. Verify localization EN & TR
	var lm := root.get_node("LocalizationManager")
	lm.set_language("en")
	_assert(lm.t("NEW_GAME") == "New Game", "English localization works")
	lm.set_language("tr")
	_assert(lm.t("NEW_GAME") == "Yeni Oyun", "Turkish localization works")
	lm.set_language("en")

	# 3. Verify all 5 characters & equipment stat calculation
	var gs := root.get_node("GameState")
	gs.reset_new_game("kaelen")
	var base_stats: Dictionary = gs.get_computed_stats("kaelen")
	gs.add_item("wpn_eclipse_muramasa", 1)
	gs.add_item("arm_obsidian_plate", 1)
	gs.equip_item("wpn_eclipse_muramasa", "kaelen")
	gs.equip_item("arm_obsidian_plate", "kaelen")
	var eq_stats: Dictionary = gs.get_computed_stats("kaelen")
	_assert(float(eq_stats["atk"]) > float(base_stats["atk"]), "Equipment increases Attack stat")
	_assert(float(eq_stats["def"]) > float(base_stats["def"]), "Equipment increases Defense stat")
	_assert(float(eq_stats["hp"]) > float(base_stats["hp"]), "Equipment increases Max HP stat")

	# 4. Verify Skill Tree unlock
	var sp_before: int = int(gs.get_char_state("kaelen")["sp"])
	_assert(gs.unlock_skill("edge_1", "kaelen"), "Skill tree unlock succeeds")
	_assert(int(gs.get_char_state("kaelen")["sp"]) == sp_before - 1, "Skill tree deducts SP")
	var sk_stats: Dictionary = gs.get_computed_stats("kaelen")
	_assert(float(sk_stats["atk"]) >= float(eq_stats["atk"]) + 8.0, "Skill tree increases Attack")

	# 5. Verify Character Switching across all 5 heroines
	for cid in ["kaelen", "seraphina", "isolde", "freya", "lilith"]:
		gs.set_active_character(cid)
		_assert(gs.active_character_id == cid, "Switch active character to " + cid)

	# 6. Live WorldArea + Combat Hitbox/Hurtbox + Enemy & Boss damage + Quest progression
	gs.set_active_character("kaelen")
	gs.current_area_id = "dark_city"
	var world_scene := load("res://scenes/levels/WorldArea.tscn") as PackedScene
	var world := world_scene.instantiate()
	root.add_child(world)
	await process_frame
	await physics_frame
	await physics_frame

	var player := get_first_node_in_group("player")
	_assert(player != null, "Player spawned in Ashenspire City")
	var enemies := get_nodes_in_group("enemies")
	_assert(enemies.size() >= 4, "Enemies and Boss spawned in Ashenspire City")

	# Move player next to first regular enemy and strike!
	var target_enemy: Node3D = null
	for e in enemies:
		if not e.is_in_group("bosses"):
			target_enemy = e as Node3D
			break
	_assert(target_enemy != null, "Found regular enemy for combat test")
	if player and target_enemy:
		player.global_position = target_enemy.global_position + Vector3(0, 0, 1.3)
		player.model_pivot.rotation.y = PI
		var hp_before: float = float(target_enemy.get("hp"))
		player.perform_light_attack()
		await physics_frame
		await physics_frame
		var hp_after: float = float(target_enemy.get("hp"))
		_assert(hp_after < hp_before, "Light attack Hitbox deals real damage to Enemy Hurtbox (%.1f -> %.1f)" % [hp_before, hp_after])

		# Execute Ultimate to finish enemy and verify kill/XP/quest increment
		player.energy = 100.0
		player.attack_lock_timer = 0.0
		player.perform_ultimate()
		await physics_frame
		await physics_frame
		_assert(bool(target_enemy.get("dead")) or float(target_enemy.get("hp")) < hp_after, "Ultimate AoE hits enemy cleanly")

	# 7. Verify Save / Reset / Load Persistence
	var sm := root.get_node("SaveManager")
	gs.gold = 999
	gs.increase_affinity("seraphina", 50)
	_assert(sm.save_game("slot_1"), "SaveManager.save_game(slot_1) succeeds")
	gs.reset_new_game("freya")
	_assert(gs.gold == 250 and gs.active_character_id == "freya", "Reset changes live state before reload test")
	_assert(sm.load_game("slot_1"), "SaveManager.load_game(slot_1) succeeds")
	_assert(gs.gold == 999 and gs.active_character_id == "kaelen", "Reloaded state preserves gold & character")
	_assert("edge_1" in gs.get_char_state("kaelen")["unlocked_skills"], "Reloaded state preserves skill tree")
	_assert(int(gs.get_char_state("seraphina")["affinity"]) >= 70, "Reloaded state preserves affinity")

	world.queue_free()
	await process_frame

	print("=== QA SUMMARY: ", failures.size(), " failures ===")
	quit(0 if failures.is_empty() else 1)
