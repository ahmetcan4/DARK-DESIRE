extends SceneTree


func _init() -> void:
	call_deferred("_capture")


func _save_shot(filename: String) -> void:
	await process_frame
	await process_frame
	await process_frame
	var img := root.get_texture().get_image()
	if img:
		var path := "res://screenshots/%s" % filename
		img.save_png(ProjectSettings.globalize_path(path))
		print("Captured screenshot: ", path)


func _capture() -> void:
	await process_frame
	var sm := root.get_node("SettingsManager")
	sm.apply_preset(1)

	# 1. Main Menu (Heroine on pedestal + rim light)
	var mm := (load("res://scenes/menus/MainMenu.tscn") as PackedScene).instantiate()
	root.add_child(mm)
	await _save_shot("01_main_menu.png")
	mm.queue_free()
	await process_frame

	# 2. Character Select (Alt couture preview on pedestal + stats card)
	var cs := (load("res://scenes/menus/CharacterSelect.tscn") as PackedScene).instantiate()
	root.add_child(cs)
	cs._select_char("seraphina")
	await _save_shot("02_character_select.png")
	cs.queue_free()
	await process_frame

	# 3. Velvet Sanctum Hub
	var gs := root.get_node("GameState")
	gs.reset_new_game("kaelen")
	gs.current_area_id = "hub"
	var w_hub := (load("res://scenes/levels/WorldArea.tscn") as PackedScene).instantiate()
	root.add_child(w_hub)
	await _save_shot("03_velvet_sanctum_hub.png")
	w_hub.queue_free()
	await process_frame

	# 4. Ashenspire City Combat + Boss Encounter
	gs.set_active_character("isolde")
	gs.current_area_id = "dark_city"
	var w_city := (load("res://scenes/levels/WorldArea.tscn") as PackedScene).instantiate()
	root.add_child(w_city)
	await process_frame
	await physics_frame
	var player := get_first_node_in_group("player")
	var boss := get_first_node_in_group("bosses")
	if player and boss:
		player.global_position = boss.global_position + Vector3(0, 0, 5.2)
		player.model_pivot.rotation.y = PI
		player.energy = 100.0
		player.perform_ultimate()
	await _save_shot("04_ashenspire_boss_combat.png")
	w_city.queue_free()
	await process_frame

	# 5. Sunless Sanctuary (Ancient Temple) + High Priestess Vaelora
	gs.set_active_character("freya")
	gs.current_area_id = "ancient_temple"
	var w_temple := (load("res://scenes/levels/WorldArea.tscn") as PackedScene).instantiate()
	root.add_child(w_temple)
	await process_frame
	await physics_frame
	player = get_first_node_in_group("player")
	boss = get_first_node_in_group("bosses")
	if player and boss:
		player.global_position = boss.global_position + Vector3(0, 0, 6.2)
		player.model_pivot.rotation.y = PI
	await _save_shot("05_ancient_temple_vaelora.png")
	w_temple.queue_free()
	await process_frame

	# 6. Throne of Endless Desire (Final Arena) + Archfiend Azrael
	gs.set_active_character("lilith")
	gs.current_area_id = "final_arena"
	var w_final := (load("res://scenes/levels/WorldArea.tscn") as PackedScene).instantiate()
	root.add_child(w_final)
	await process_frame
	await physics_frame
	player = get_first_node_in_group("player")
	boss = get_first_node_in_group("bosses")
	if player and boss:
		player.global_position = boss.global_position + Vector3(0, 0, 6.4)
		player.model_pivot.rotation.y = PI
		player.energy = 100.0
		player.perform_special(0)
	await _save_shot("06_final_arena_azrael.png")
	w_final.queue_free()
	await process_frame

	quit(0)
