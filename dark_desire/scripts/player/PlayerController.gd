class_name PlayerController
extends CharacterBody3D

const GRAVITY := 24.0
const JUMP_VELOCITY := 9.2

var hp: float = 140.0
var max_hp: float = 140.0
var stamina: float = 110.0
var max_stamina: float = 110.0
var energy: float = 35.0
var max_energy: float = 100.0

var combo_step: int = 0
var combo_reset_timer: float = 0.0
var combo_hits: int = 0
var combo_decay_timer: float = 0.0
var attack_lock_timer: float = 0.0
var dodge_timer: float = 0.0
var invuln_timer: float = 0.0
var block_active: bool = false
var parry_window_timer: float = 0.0
var counter_empowered_timer: float = 0.0
var dead: bool = false

var air_combo_count: int = 0
var special_cooldowns: Array[float] = [0.0, 0.0, 0.0]
var ultimate_cooldown: float = 0.0
var dodge_dir: Vector3 = Vector3.FORWARD
var current_interactable: Node = null
var current_model_node: Node3D = null
var anim_player: AnimationPlayer = null

@onready var model_pivot: Node3D = $ModelPivot
@onready var camera_rig: CameraRig = $CameraRig
@onready var hitbox: Hitbox = $ModelPivot/Hitbox
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var interact_sensor: Area3D = $InteractSensor


func _ready() -> void:
	add_to_group("player")
	hurtbox.owner_actor = self
	if hitbox:
		hitbox.hit_landed.connect(_on_hitbox_landed)
	GameEvents.active_character_changed.connect(_on_character_changed)
	GameEvents.character_stats_updated.connect(_on_stats_updated)
	interact_sensor.area_entered.connect(_on_interact_entered)
	interact_sensor.area_exited.connect(_on_interact_exited)
	_load_active_character_model()
	_refresh_stats(true)


func _on_character_changed(_cid: String) -> void:
	_load_active_character_model()
	_refresh_stats(true)


func _on_stats_updated(_cid: String) -> void:
	_refresh_stats(false)


func _refresh_stats(full_restore: bool) -> void:
	var st := GameState.get_computed_stats()
	var old_max := max_hp
	max_hp = float(st["hp"])
	max_stamina = float(st["stamina"])
	if full_restore:
		hp = max_hp
		stamina = max_stamina
	elif max_hp > old_max:
		hp = minf(max_hp, hp + (max_hp - old_max))
	else:
		hp = minf(hp, max_hp)
	_emit_vitals()


func _emit_vitals() -> void:
	GameEvents.player_vitals_changed.emit(hp, max_hp, stamina, max_stamina, energy, max_energy)


func _load_active_character_model() -> void:
	if current_model_node:
		current_model_node.queue_free()
		current_model_node = null
		anim_player = null

	var cid := GameState.active_character_id
	var cdef: Dictionary = DataRegistry.characters.get(cid, {})
	var cstate := GameState.get_char_state(cid)
	var use_alt := String(cstate.get("outfit", "default")) == "alt"
	var path := String(cdef.get("model_alt" if use_alt else "model_default", ""))
	if path != "" and ResourceLoader.exists(path):
		var packed := load(path) as PackedScene
		if packed:
			current_model_node = packed.instantiate()
			model_pivot.add_child(current_model_node)
			anim_player = _find_anim_player(current_model_node)
			_play_anim("Idle")


func _find_anim_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for c in node.get_children():
		var found := _find_anim_player(c)
		if found:
			return found
	return null


func _play_anim(anim_name: String, force: bool = false) -> void:
	if anim_player == null:
		return
	var resolved := anim_name
	if not anim_player.has_animation(resolved):
		for key in anim_player.get_animation_list():
			if key.to_lower() == anim_name.to_lower():
				resolved = key
				break
	if anim_player.has_animation(resolved):
		if force or anim_player.current_animation != resolved:
			anim_player.play(resolved, 0.08)


func _unhandled_input(event: InputEvent) -> void:
	if dead:
		return
	if event.is_action_pressed("lock_on"):
		_toggle_lock_on()
	elif event.is_action_pressed("interact") and current_interactable:
		if current_interactable.has_method("interact"):
			current_interactable.interact(self)
	elif event.is_action_pressed("use_potion"):
		use_healing_potion()
	elif event.is_action_pressed("dodge"):
		perform_dodge()
	elif event.is_action_pressed("light_attack"):
		perform_light_attack()
	elif event.is_action_pressed("heavy_attack"):
		perform_heavy_attack()
	elif event.is_action_pressed("special_1"):
		perform_special(0)
	elif event.is_action_pressed("special_2"):
		perform_special(1)
	elif event.is_action_pressed("special_3"):
		perform_special(2)
	elif event.is_action_pressed("ultimate"):
		perform_ultimate()


func _physics_process(delta: float) -> void:
	if dead:
		return

	for i in range(3):
		special_cooldowns[i] = maxf(0.0, special_cooldowns[i] - delta)
	ultimate_cooldown = maxf(0.0, ultimate_cooldown - delta)
	invuln_timer = maxf(0.0, invuln_timer - delta)
	parry_window_timer = maxf(0.0, parry_window_timer - delta)
	counter_empowered_timer = maxf(0.0, counter_empowered_timer - delta)

	if combo_reset_timer > 0.0:
		combo_reset_timer -= delta
		if combo_reset_timer <= 0.0:
			combo_step = 0

	if combo_decay_timer > 0.0:
		combo_decay_timer -= delta
		if combo_decay_timer <= 0.0 and combo_hits > 0:
			combo_hits = 0
			GameEvents.combo_updated.emit(0, 1.0)

	# Block & parry window
	var wants_block := Input.is_action_pressed("block") and attack_lock_timer <= 0.0 and dodge_timer <= 0.0
	if wants_block and not block_active:
		parry_window_timer = 0.28
	block_active = wants_block

	# Stamina regeneration
	if dodge_timer <= 0.0 and not Input.is_action_pressed("sprint") and attack_lock_timer <= 0.0:
		stamina = minf(max_stamina, stamina + 24.0 * delta)
	_emit_vitals()

	if is_on_floor():
		air_combo_count = 0
	else:
		velocity.y -= GRAVITY * delta

	if Input.is_action_just_pressed("jump") and is_on_floor() and dodge_timer <= 0.0:
		velocity.y = JUMP_VELOCITY
		_play_anim("Jump", true)

	if dodge_timer > 0.0:
		dodge_timer -= delta
		velocity.x = dodge_dir.x * 16.5
		velocity.z = dodge_dir.z * 16.5
		move_and_slide()
		return

	if attack_lock_timer > 0.0:
		attack_lock_timer -= delta
		velocity.x = move_toward(velocity.x, 0.0, 22.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 22.0 * delta)
		move_and_slide()
		return

	var input_vec := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var cam_fwd := camera_rig.get_cam_forward_xz() if camera_rig else Vector3.FORWARD
	var cam_rt := camera_rig.get_cam_right_xz() if camera_rig else Vector3.RIGHT
	var move_dir := (cam_rt * input_vec.x - cam_fwd * input_vec.y)
	if move_dir.length_squared() > 0.001:
		move_dir = move_dir.normalized()

	var stats := GameState.get_computed_stats()
	var base_spd := float(stats["speed"])
	var is_sprinting := Input.is_action_pressed("sprint") and stamina > 4.0 and move_dir.length_squared() > 0.1
	if is_sprinting:
		stamina = maxf(0.0, stamina - 16.0 * delta)
		base_spd *= 1.45
	elif block_active:
		base_spd *= 0.45

	if move_dir.length_squared() > 0.001:
		velocity.x = move_dir.x * base_spd
		velocity.z = move_dir.z * base_spd
		var target_yaw := atan2(move_dir.x, move_dir.z)
		model_pivot.rotation.y = lerp_angle(model_pivot.rotation.y, target_yaw, clampf(delta * 14.0, 0.0, 1.0))
		if is_on_floor():
			_play_anim("Run" if is_sprinting else "Walk")
	else:
		velocity.x = move_toward(velocity.x, 0.0, 28.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 28.0 * delta)
		if is_on_floor():
			_play_anim("Idle")

	if not is_on_floor() and velocity.y < -1.0:
		_play_anim("Fall")

	if camera_rig and is_instance_valid(camera_rig.locked_target) and move_dir.length_squared() < 0.05:
		var to_t := camera_rig.locked_target.global_position - global_position
		model_pivot.rotation.y = atan2(to_t.x, to_t.z)

	move_and_slide()


func perform_dodge() -> void:
	if dead or dodge_timer > 0.0 or stamina < 18.0:
		return
	stamina -= 18.0
	attack_lock_timer = 0.0
	dodge_timer = 0.28
	invuln_timer = 0.34
	var input_vec := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if input_vec.length_squared() > 0.05 and camera_rig:
		dodge_dir = (camera_rig.get_cam_right_xz() * input_vec.x - camera_rig.get_cam_forward_xz() * input_vec.y).normalized()
	else:
		dodge_dir = Vector3(sin(model_pivot.rotation.y), 0.0, cos(model_pivot.rotation.y)).normalized()
	model_pivot.rotation.y = atan2(dodge_dir.x, dodge_dir.z)
	_play_anim("Dodge", true)
	AudioManager.play_sfx("dodge_whoosh")
	_emit_vitals()


func perform_light_attack() -> void:
	if dead or dodge_timer > 0.0 or attack_lock_timer > 0.08:
		return
	var in_air := not is_on_floor()
	var stats := GameState.get_computed_stats()
	var cdef: Dictionary = DataRegistry.characters[GameState.active_character_id]
	var accent: Color = cdef["accent_color"]

	if in_air:
		if air_combo_count >= 3:
			return
		air_combo_count += 1
		velocity.y = 4.6
		attack_lock_timer = 0.26
		_play_anim("Attack%d" % ((air_combo_count % 2) + 1), true)
		_spawn_melee_strike(float(stats["atk"]) * 1.05, 20.0, 1.5, false, accent, 5.2)
		AudioManager.play_sfx("slash_light")
		return

	combo_step = (combo_step % 3) + 1
	combo_reset_timer = 0.95
	attack_lock_timer = 0.24 if combo_step < 3 else 0.34
	var mult: float = [0.0, 1.0, 1.22, 1.60][combo_step]
	if counter_empowered_timer > 0.0:
		mult *= 1.65
		counter_empowered_timer = 0.0

	_face_target_or_forward()
	var lunge_spd := 7.8 if GameState.active_character_id == "seraphina" else (6.5 if combo_step == 3 else 4.4)
	var lunge := Vector3(sin(model_pivot.rotation.y), 0.0, cos(model_pivot.rotation.y)) * lunge_spd
	velocity.x = lunge.x
	velocity.z = lunge.z

	_play_anim("Attack%d" % combo_step, true)
	if GameState.active_character_id == "isolde":
		_fire_arcane_bolt(float(stats["atk"]) * mult, accent)
	elif GameState.active_character_id == "lilith" and combo_step == 3:
		_fire_arcane_bolt(float(stats["atk"]) * mult * 0.85, accent, 22.0, true)
		_spawn_melee_strike(float(stats["atk"]) * mult * 0.65, 18.0, 3.0, true, accent, 0.0)
	else:
		_spawn_melee_strike(float(stats["atk"]) * mult, 18.0 * mult, 3.2 if combo_step == 3 else 1.5, combo_step == 3, accent, 0.0)
	AudioManager.play_sfx("slash_light")


func perform_heavy_attack() -> void:
	if dead or dodge_timer > 0.0 or attack_lock_timer > 0.12 or stamina < 15.0:
		return
	stamina -= 15.0
	var stats := GameState.get_computed_stats()
	var cdef: Dictionary = DataRegistry.characters[GameState.active_character_id]
	var accent: Color = cdef["accent_color"]
	_face_target_or_forward()

	if not is_on_floor():
		# Air Slam Finisher
		velocity.y = -20.0
		attack_lock_timer = 0.40
		_play_anim("HeavyAttack", true)
		_spawn_melee_strike(float(stats["atk"]) * 1.95, 50.0, 6.5, true, accent, -4.0)
		AudioManager.play_sfx("slash_heavy")
		return

	# Branching Combo Launcher (L -> H or L -> L -> H) vs Heavy Ground Cleave
	var is_launcher := combo_step >= 1
	attack_lock_timer = 0.44
	var lunge := Vector3(sin(model_pivot.rotation.y), 0.0, cos(model_pivot.rotation.y)) * 6.2
	velocity.x = lunge.x
	velocity.z = lunge.z
	_play_anim("HeavyAttack", true)
	var launch := 8.8 if is_launcher else 2.5
	var stag := 52.0 if GameState.active_character_id == "freya" else 44.0
	if GameState.active_character_id == "isolde":
		_spawn_aoe_strike(float(stats["atk"]) * 1.85, stag, 4.6, accent, 0.0)
	else:
		_spawn_melee_strike(float(stats["atk"]) * (2.05 if is_launcher else 1.85), stag, 5.8, true, accent, launch)
	AudioManager.play_sfx("slash_heavy")
	combo_step = 0
	_emit_vitals()


func _on_hitbox_landed(_hb: Area3D, info: DamageInfo) -> void:
	if camera_rig:
		camera_rig.add_shake(0.26 if info.is_heavy else 0.12)
		if info.is_heavy or info.is_crit:
			camera_rig.trigger_hitstop(0.038)


func perform_special(slot: int) -> void:
	if dead or slot < 0 or slot > 2:
		return
	if special_cooldowns[slot] > 0.0:
		return
	var cdef: Dictionary = DataRegistry.characters[GameState.active_character_id]
	var sp: Dictionary = cdef["specials"][slot]
	var cost := float(sp["cost"])
	if energy < cost:
		return
	energy -= cost
	special_cooldowns[slot] = float(sp["cd"])
	attack_lock_timer = 0.42
	_face_target_or_forward()
	_play_anim("Special", true)

	var stats := GameState.get_computed_stats()
	var accent: Color = cdef["accent_color"]
	var dmg := float(stats["atk"]) * float(sp["mult"]) * float(stats["skill_mult"])

	if sp.has("heal"):
		hp = minf(max_hp, hp + float(sp["heal"]))
	if sp.get("teleport", false):
		var fwd := Vector3(sin(model_pivot.rotation.y), 0.0, cos(model_pivot.rotation.y))
		global_position += fwd * 4.2
		invuln_timer = 0.35

	var r_range := float(sp.get("range", 5.0))
	var stag := float(sp.get("stagger", 30.0))
	var bleed := float(sp.get("bleed", 0.0))

	if GameState.active_character_id == "isolde" and slot != 2:
		_fire_arcane_bolt(dmg, accent, stag, true)
	else:
		_spawn_aoe_strike(dmg, stag, r_range, accent, bleed)

	AudioManager.play_sfx("magic_cast")
	if camera_rig:
		camera_rig.add_shake(0.32)
	_emit_vitals()


func perform_ultimate() -> void:
	if dead or ultimate_cooldown > 0.0 or energy < 100.0:
		return
	energy = 0.0
	var cdef: Dictionary = DataRegistry.characters[GameState.active_character_id]
	var ult: Dictionary = cdef["ultimate"]
	ultimate_cooldown = float(ult["cd"])
	attack_lock_timer = 0.85
	invuln_timer = 1.0
	_face_target_or_forward()
	_play_anim("Ultimate", true)

	var stats := GameState.get_computed_stats()
	var accent: Color = cdef["accent_color"]
	var dmg := float(stats["atk"]) * float(ult["mult"]) * float(stats["skill_mult"])
	_spawn_aoe_strike(dmg, float(ult.get("stagger", 70.0)), float(ult.get("range", 7.0)), accent, 15.0)
	VfxFactory.spawn_impact_burst(get_parent(), global_position + Vector3(0, 1.0, 0), accent, 2.5)
	AudioManager.play_sfx("ultimate_burst")
	if camera_rig:
		camera_rig.add_shake(0.65)
		camera_rig.trigger_hitstop(0.08)
	_emit_vitals()


func use_healing_potion() -> void:
	if dead or hp >= max_hp:
		return
	if GameState.consume_item("con_crimson_elixir"):
		hp = minf(max_hp, hp + 85.0)
		VfxFactory.spawn_impact_burst(get_parent(), global_position + Vector3(0, 1.0, 0), Color(1.0, 0.3, 0.5), 1.1)
		AudioManager.play_sfx("level_up")
		_emit_vitals()


func _face_target_or_forward() -> void:
	if camera_rig and is_instance_valid(camera_rig.locked_target):
		var d := camera_rig.locked_target.global_position - global_position
		model_pivot.rotation.y = atan2(d.x, d.z)


func _spawn_melee_strike(base_dmg: float, stag: float, kb: float, heavy: bool, color: Color, launch_v: float) -> void:
	var stats := GameState.get_computed_stats()
	var is_crit := randf() < float(stats["crit"])
	var dmg := base_dmg * (1.55 if is_crit else 1.0) * _combo_multiplier()
	var fwd := Vector3(sin(model_pivot.rotation.y), 0.0, cos(model_pivot.rotation.y))

	var info := DamageInfo.new()
	info.attacker = self
	info.amount = dmg
	info.stagger_damage = stag
	info.knockback = fwd * kb
	info.launch_velocity = launch_v
	info.is_heavy = heavy
	info.is_crit = is_crit
	info.bleed_damage = 8.0 if GameState.active_character_id == "kaelen" else 0.0

	if hitbox:
		hitbox.activate(info, 0.22)
	VfxFactory.spawn_slash_arc(get_parent(), global_position + fwd * 1.1, model_pivot.rotation.y, color, heavy)
	energy = minf(max_energy, energy + 6.0)
	_register_combo_hit()


func _spawn_aoe_strike(base_dmg: float, stag: float, radius: float, color: Color, bleed: float = 0.0) -> void:
	var stats := GameState.get_computed_stats()
	var is_crit := randf() < float(stats["crit"])
	var dmg := base_dmg * (1.55 if is_crit else 1.0)
	VfxFactory.spawn_impact_burst(get_parent(), global_position + Vector3(0, 1.0, 0), color, radius * 0.35)
	for node in get_tree().get_nodes_in_group("enemies"):
		if node is Node3D and node.has_method("receive_damage"):
			var d: float = (node as Node3D).global_position.distance_to(global_position)
			if d <= radius:
				var info := DamageInfo.new()
				info.attacker = self
				info.amount = dmg
				info.stagger_damage = stag
				info.knockback = ((node as Node3D).global_position - global_position).normalized() * 6.5
				info.is_heavy = true
				info.is_crit = is_crit
				info.bleed_damage = bleed
				info.hit_pos = (node as Node3D).global_position + Vector3(0, 1.0, 0)
				node.receive_damage(info)
	_register_combo_hit()


func _fire_arcane_bolt(base_dmg: float, color: Color, stag: float = 18.0, heavy: bool = false) -> void:
	var stats := GameState.get_computed_stats()
	var is_crit := randf() < float(stats["crit"])
	var info := DamageInfo.new()
	info.attacker = self
	info.amount = base_dmg * (1.55 if is_crit else 1.0)
	info.stagger_damage = stag
	info.is_heavy = heavy
	info.is_crit = is_crit
	var fwd := Vector3(sin(model_pivot.rotation.y), 0.0, cos(model_pivot.rotation.y)).normalized()
	info.knockback = fwd * 3.5

	var proj := CombatProjectile.new()
	proj.setup(global_position + Vector3(0, 1.25, 0) + fwd * 0.9, fwd, info, color, 22.0, 32)
	get_parent().add_child(proj)
	energy = minf(max_energy, energy + 8.0)


func _combo_multiplier() -> float:
	return 1.0 + minf(combo_hits * 0.025, 0.5)


func _register_combo_hit() -> void:
	combo_hits += 1
	combo_decay_timer = 3.2
	GameEvents.combo_updated.emit(combo_hits, _combo_multiplier())


func receive_damage(info: DamageInfo) -> void:
	if dead or info == null:
		return
	if invuln_timer > 0.0:
		# Perfect Dodge triggered!
		energy = minf(max_energy, energy + 28.0)
		GameEvents.damage_dealt.emit(global_position + Vector3(0, 2.0, 0), 0, false, false, LocalizationManager.t("PERFECT_DODGE"))
		if camera_rig:
			camera_rig.trigger_hitstop(0.06)
		_emit_vitals()
		return

	if block_active and not info.is_unblockable:
		if parry_window_timer > 0.0:
			# Timed Parry!
			counter_empowered_timer = 2.5
			energy = minf(max_energy, energy + 35.0)
			AudioManager.play_sfx("parry_clang")
			VfxFactory.spawn_impact_burst(get_parent(), global_position + Vector3(0, 1.1, 0), Color(1.0, 0.85, 0.25), 1.4)
			GameEvents.damage_dealt.emit(global_position + Vector3(0, 2.0, 0), 0, true, false, LocalizationManager.t("PARRY"))
			if info.attacker and info.attacker.has_method("apply_parry_stagger"):
				info.attacker.apply_parry_stagger(55.0)
			if camera_rig:
				camera_rig.trigger_hitstop(0.07)
			return
		# Standard Block mitigates 65%
		var chip := maxf(1.0, info.amount * 0.35)
		hp = maxf(0.0, hp - chip)
		stamina = maxf(0.0, stamina - 14.0)
		AudioManager.play_sfx("parry_clang")
		GameEvents.damage_dealt.emit(global_position + Vector3(0, 1.8, 0), int(round(chip)), false, true, "")
		_emit_vitals()
		if hp <= 0.0:
			_die()
		return

	var stats := GameState.get_computed_stats()
	var mitigation := 100.0 / (100.0 + float(stats["def"]) * 2.5)
	var dmg := maxf(1.0, info.amount * mitigation)
	hp = maxf(0.0, hp - dmg)
	velocity += info.knockback * 0.45
	_play_anim("Hit", true)
	AudioManager.play_sfx("hit_impact")
	if camera_rig:
		camera_rig.add_shake(0.35)
	GameEvents.damage_dealt.emit(global_position + Vector3(0, 1.8, 0), int(round(dmg)), info.is_crit, true, "")
	_emit_vitals()
	if hp <= 0.0:
		_die()


func _die() -> void:
	dead = true
	_play_anim("Death", true)
	AudioManager.play_sfx("enemy_death")
	GameEvents.game_over_triggered.emit()


func _toggle_lock_on() -> void:
	if camera_rig == null:
		return
	if is_instance_valid(camera_rig.locked_target):
		camera_rig.locked_target = null
		return
	var best: Node3D = null
	var best_d := 22.0
	for e in get_tree().get_nodes_in_group("enemies"):
		if e is Node3D and not e.get("dead"):
			var d := (e as Node3D).global_position.distance_to(global_position)
			if d < best_d:
				best_d = d
				best = e as Node3D
	camera_rig.locked_target = best


func _on_interact_entered(area: Area3D) -> void:
	current_interactable = area
	var msg := String(area.get_meta("prompt_text", LocalizationManager.t("INTERACT_TALK")))
	GameEvents.interaction_prompt_changed.emit(true, msg)


func _on_interact_exited(area: Area3D) -> void:
	if current_interactable == area:
		current_interactable = null
		GameEvents.interaction_prompt_changed.emit(false, "")
