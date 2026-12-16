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
	print("=== DARK DESIRE EXPANDED QA SUITE ===")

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

	# 3. Verify equipment stats, weapon upgrade & negative quantity/gold guards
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

	gs.add_item("acc_ruby_choker", -5)
	_assert(not gs.inventory.has("acc_ruby_choker"), "Negative add_item quantity is rejected")
	gs.add_gold(-999999)
	_assert(gs.gold == 0, "Negative gold delta clamps to 0")
	gs.add_gold(500)
	_assert(gs.upgrade_weapon("kaelen"), "Weapon upgrade succeeds when resources sufficient")
	_assert(int(gs.get_char_state("kaelen")["weapon_tier"]) == 2, "Weapon tier increments to 2")

	# 4. Verify Skill Tree unlock
	var sp_before: int = int(gs.get_char_state("kaelen")["sp"])
	_assert(gs.unlock_skill("edge_1", "kaelen"), "Skill tree unlock succeeds")
	_assert(int(gs.get_char_state("kaelen")["sp"]) == sp_before - 1, "Skill tree deducts SP")
	var sk_stats: Dictionary = gs.get_computed_stats("kaelen")
	_assert(float(sk_stats["atk"]) >= float(eq_stats["atk"]) + 8.0, "Skill tree increases Attack")

	var dmg_script := load("res://scripts/combat/DamageInfo.gd") as Script
	var proj_script := load("res://scripts/combat/Projectile.gd") as Script

	# 5. Verify all 9 world areas instantiate cleanly
	var world_scene := load("res://scenes/levels/WorldArea.tscn") as PackedScene
	for aid in ["hub", "ancient_temple", "haunted_forest", "underground_dungeon", "demonic_castle", "final_arena", "training_arena", "boss_rush", "dark_city"]:
		gs.current_area_id = aid
		var w_test := world_scene.instantiate()
		root.add_child(w_test)
		await process_frame
		await physics_frame
		var p_in_area := get_first_node_in_group("player")
		_assert(p_in_area != null, "Area instantiated with Player: " + aid)
		if aid != "dark_city":
			w_test.queue_free()
			await process_frame
		else:
			var world := w_test
			var player := p_in_area
			var enemies := get_nodes_in_group("enemies")
			_assert(enemies.size() >= 4, "Enemies and Boss spawned in Ashenspire City")

			var reg_enemies: Array = []
			for e in enemies:
				if not e.is_in_group("bosses"):
					reg_enemies.append(e)
			_assert(reg_enemies.size() >= 2, "Found >=2 regular enemies for friendly-fire & combat tests")

			# 6. Friendly-fire prevention (Hitbox & Projectile)
			if reg_enemies.size() >= 2:
				var e1: Node3D = reg_enemies[0] as Node3D
				var e2: Node3D = reg_enemies[1] as Node3D
				e1.global_position = Vector3(0, 0.2, 18)
				e2.global_position = Vector3(0, 0.2, 19.2)
				e1.get("model_pivot").rotation.y = 0.0
				var e2_hp_before: float = float(e2.get("hp"))
				var ff_info = dmg_script.new()
				ff_info.attacker = e1
				ff_info.amount = 50.0
				e1.get("hitbox").activate(ff_info, 0.25)
				await physics_frame
				await physics_frame
				_assert(is_equal_approx(float(e2.get("hp")), e2_hp_before), "Enemy Hitbox does NOT damage another Enemy (friendly-fire prevented)")

				var proj = proj_script.new()
				proj.setup(e2.global_position + Vector3(0, 0.9, -0.5), Vector3(0, 0, 1), ff_info, Color.RED, 20.0, 32)
				world.add_child(proj)
				await physics_frame
				await physics_frame
				_assert(is_equal_approx(float(e2.get("hp")), e2_hp_before), "Enemy Projectile does NOT damage another Enemy")
				if is_instance_valid(proj):
					proj.queue_free()

			# 7. Combat: All 5 heroines attack, Launcher, Air Combo, Timed Parry, Perfect Dodge
			if player:
				for cid in ["kaelen", "seraphina", "isolde", "freya", "lilith"]:
					gs.set_active_character(cid)
					await process_frame
					player.attack_lock_timer = 0.0
					player.stamina = player.max_stamina
					player.energy = 100.0
					player.perform_light_attack()
					player.attack_lock_timer = 0.0
					player.perform_heavy_attack()
					player.attack_lock_timer = 0.0
					player.special_cooldowns.fill(0.0)
					player.energy = 100.0
					player.perform_special(0)
					player.attack_lock_timer = 0.0
					player.ultimate_cooldown = 0.0
					player.energy = 100.0
					player.perform_ultimate()
					_assert(player.ultimate_cooldown > 0.0, "Heroine full combat kit executes cleanly: " + cid)

				# Light -> Heavy Launcher & Air Juggle test
				gs.set_active_character("kaelen")
				player.attack_lock_timer = 0.0
				player.combo_step = 1
				player.perform_heavy_attack()
				player.global_position.y += 2.6
				player.velocity.y = 4.5
				await physics_frame
				await physics_frame
				player.attack_lock_timer = 0.0
				player.perform_light_attack()
				_assert(player.air_combo_count == 1, "Air juggle increments air_combo_count")
				player.global_position.y = 0.2
				player.velocity = Vector3.ZERO
				await physics_frame
				await physics_frame

				# Perfect Dodge & Timed Parry verification
				var hp_pre_dodge: float = float(player.hp)
				player.invuln_timer = 0.3
				var pre_eng: float = float(player.energy)
				var atk_info = dmg_script.new()
				atk_info.amount = 30.0
				player.receive_damage(atk_info)
				_assert(is_equal_approx(float(player.hp), hp_pre_dodge) and float(player.energy) > pre_eng, "Perfect Dodge negates damage & grants Eclipse Energy")

				player.invuln_timer = 0.0
				player.block_active = true
				player.parry_window_timer = 0.25
				player.receive_damage(atk_info)
				_assert(float(player.counter_empowered_timer) > 0.0 and is_equal_approx(float(player.hp), hp_pre_dodge), "Timed Parry negates damage & empowers next counter")
				player.block_active = false

				# Live hit on target enemy + Ultimate kill
				if reg_enemies.size() >= 1:
					var target_enemy: Node3D = reg_enemies[0] as Node3D
					player.global_position = target_enemy.global_position + Vector3(0, 0, 1.3)
					player.model_pivot.rotation.y = PI
					player.attack_lock_timer = 0.0
					var hp_before: float = float(target_enemy.get("hp"))
					player.perform_light_attack()
					await physics_frame
					await physics_frame
					var hp_after: float = float(target_enemy.get("hp"))
					_assert(hp_after < hp_before, "Light attack Hitbox deals real damage to Enemy Hurtbox (%.1f -> %.1f)" % [hp_before, hp_after])

					player.energy = 100.0
					player.attack_lock_timer = 0.0
					player.ultimate_cooldown = 0.0
					player.perform_ultimate()
					await physics_frame
					await physics_frame
					_assert(bool(target_enemy.get("dead")) or float(target_enemy.get("hp")) < hp_after, "Ultimate AoE hits enemy cleanly")

				# 8. Test all 5 unique bosses phase progression & defeat
				var boss_scene := load("res://scenes/bosses/Boss.tscn") as PackedScene
				for bid in ["boss_malakor", "boss_vaelora", "boss_morwen", "boss_kaelthar", "boss_azrael"]:
					var b := boss_scene.instantiate()
					b.call("setup_boss", bid)
					world.add_child(b)
					await process_frame
					var phase_info = dmg_script.new()
					phase_info.attacker = player
					phase_info.amount = float(b.get("max_hp")) * 0.45
					b.receive_damage(phase_info)
					_assert(int(b.get("phase")) == 2, "Boss enters Phase 2 below 60% HP: " + bid)
					phase_info.amount = float(b.get("max_hp")) * 0.45
					b.receive_damage(phase_info)
					_assert(int(b.get("phase")) == 3, "Boss enters Phase 3 below 30% HP: " + bid)
					phase_info.amount = (float(b.get("hp")) + 150.0) * 1.5
					b.receive_damage(phase_info)
					_assert(bool(b.get("dead")), "Boss dies cleanly and triggers defeat rewards: " + bid)
					await process_frame

			# 9. Verify quest progression (mq_01_ashen -> unlocks ancient_temple & activates mq_02_temple)
			gs.reset_new_game("kaelen")
			for _k in range(3):
				gs.register_enemy_kill("ash_ghoul", false, false)
			gs.register_enemy_kill("boss_malakor", false, true)
			_assert(gs.quest_states["mq_01_ashen"]["status"] == "completed", "Main quest mq_01_ashen completes cleanly")
			_assert(gs.active_quest_id == "mq_02_temple" and "ancient_temple" in gs.unlocked_areas, "Quest progression activates mq_02_temple & unlocks ancient_temple")

			world.queue_free()
			await process_frame

	# 10. Multi-slot Save / Load & Corrupt JSON Resilience
	var sm := root.get_node("SaveManager")
	gs.reset_new_game("kaelen")
	gs.increase_affinity("seraphina", 50)
	for sl in ["autosave", "slot_1", "slot_2", "slot_3"]:
		gs.gold = 900 + sl.length()
		_assert(sm.save_game(sl), "SaveManager.save_game(%s) succeeds" % sl)
		gs.reset_new_game("freya")
		_assert(sm.load_game(sl), "SaveManager.load_game(%s) succeeds" % sl)
		_assert(gs.gold == 900 + sl.length() and gs.active_character_id == "kaelen", "Slot %s round-trip restores state" % sl)

	var corrupt_path: String = sm.get_slot_path("corrupt_test")
	var cf := FileAccess.open(corrupt_path, FileAccess.WRITE)
	if cf:
		cf.store_string("{invalid_json: [1, 2")
		cf.close()
	_assert(not sm.load_game("corrupt_test"), "Corrupt JSON save fails gracefully without crashing")
	if FileAccess.file_exists(corrupt_path):
		DirAccess.remove_absolute(corrupt_path)

	print("=== QA SUMMARY: ", failures.size(), " failures ===")
	quit(0 if failures.is_empty() else 1)
