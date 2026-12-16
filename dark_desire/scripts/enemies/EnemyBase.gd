class_name EnemyBase
extends CharacterBody3D

const GRAVITY := 24.0

@export var enemy_id: String = "ash_ghoul"

enum State { IDLE, PATROL, CHASE, TELEGRAPH, ATTACK, RECOVER, DODGE, STAGGER, DEAD }

var state: State = State.PATROL
var state_timer: float = 0.0
var hp: float = 85.0
var max_hp: float = 85.0
var stagger: float = 0.0
var max_stagger: float = 35.0
var atk_damage: float = 12.0
var move_speed: float = 4.0
var is_elite: bool = false
var is_ranged: bool = false
var dodge_chance: float = 0.1
var block_chance: float = 0.0
var dead: bool = false
var bleed_timer: float = 0.0
var bleed_dps: float = 0.0
var bleed_tick: float = 0.0
var attack_cooldown: float = 0.0

var home_pos: Vector3 = Vector3.ZERO
var patrol_target: Vector3 = Vector3.ZERO
var player_ref: Node3D = null
var model_node: Node3D = null
var anim_player: AnimationPlayer = null

@onready var model_pivot: Node3D = $ModelPivot
@onready var nav_agent: NavigationAgent3D = $NavigationAgent3D
@onready var hitbox: Hitbox = $ModelPivot/Hitbox
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var hp_bar_3d: MeshInstance3D = $HpBar3D


func setup_enemy(eid: String) -> void:
	enemy_id = eid


func _ready() -> void:
	add_to_group("enemies")
	hurtbox.owner_actor = self
	home_pos = global_position
	patrol_target = home_pos + Vector3(randf_range(-4.0, 4.0), 0.0, randf_range(-4.0, 4.0))
	_apply_definition()


func _apply_definition() -> void:
	var edef: Dictionary = DataRegistry.enemies.get(enemy_id, DataRegistry.enemies["ash_ghoul"])
	var ng_mult := 1.0 + GameState.ng_plus_cycle * 0.45
	max_hp = float(edef["hp"]) * ng_mult
	hp = max_hp
	max_stagger = float(edef["stagger"]) * ng_mult
	atk_damage = float(edef["atk"]) * ng_mult
	move_speed = float(edef["speed"])
	is_elite = bool(edef.get("is_elite", false))
	is_ranged = bool(edef.get("ranged", false))
	dodge_chance = float(edef.get("dodge_chance", 0.1))
	block_chance = float(edef.get("block_chance", 0.0))

	if model_node:
		model_node.queue_free()
	var path := String(edef.get("model", ""))
	if path != "" and ResourceLoader.exists(path):
		var packed := load(path) as PackedScene
		if packed:
			model_node = packed.instantiate()
			model_pivot.add_child(model_node)
			anim_player = _find_anim(model_node)
			_play_anim("Idle")


func _find_anim(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n as AnimationPlayer
	for c in n.get_children():
		var f := _find_anim(c)
		if f:
			return f
	return null


func _play_anim(anim_name: String, force: bool = false) -> void:
	if anim_player == null:
		return
	if anim_player.has_animation(anim_name):
		if force or anim_player.current_animation != anim_name:
			anim_player.play(anim_name, 0.1)


func _physics_process(delta: float) -> void:
	if dead:
		return

	if not is_on_floor():
		velocity.y -= GRAVITY * delta

	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	stagger = maxf(0.0, stagger - 4.0 * delta)

	if bleed_timer > 0.0:
		bleed_timer -= delta
		bleed_tick += delta
		if bleed_tick >= 0.6:
			bleed_tick = 0.0
			_apply_raw_damage(bleed_dps, false, Color(0.95, 0.15, 0.25))

	if player_ref == null or not is_instance_valid(player_ref):
		player_ref = get_tree().get_first_node_in_group("player") as Node3D

	state_timer = maxf(0.0, state_timer - delta)

	match state:
		State.PATROL:
			_process_patrol(delta)
		State.CHASE:
			_process_chase(delta)
		State.TELEGRAPH:
			velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
			if state_timer <= 0.0:
				_execute_attack()
		State.ATTACK:
			if state_timer <= 0.0:
				state = State.RECOVER
				state_timer = 0.55
		State.RECOVER:
			velocity.x = move_toward(velocity.x, 0.0, 18.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 18.0 * delta)
			if state_timer <= 0.0:
				state = State.CHASE
		State.DODGE:
			if state_timer <= 0.0:
				state = State.CHASE
		State.STAGGER:
			velocity.x = move_toward(velocity.x, 0.0, 14.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 14.0 * delta)
			if state_timer <= 0.0:
				stagger = 0.0
				state = State.CHASE

	move_and_slide()
	_update_hp_bar()


func _process_patrol(delta: float) -> void:
	if player_ref and global_position.distance_to(player_ref.global_position) <= 16.0:
		state = State.CHASE
		return
	var to_p := patrol_target - global_position
	to_p.y = 0.0
	if to_p.length() < 1.0:
		patrol_target = home_pos + Vector3(randf_range(-5.0, 5.0), 0.0, randf_range(-5.0, 5.0))
	else:
		var dir := to_p.normalized()
		velocity.x = dir.x * move_speed * 0.45
		velocity.z = dir.z * move_speed * 0.45
		model_pivot.rotation.y = lerp_angle(model_pivot.rotation.y, atan2(dir.x, dir.z), clampf(delta * 8.0, 0.0, 1.0))
		_play_anim("Walk")


func _process_chase(delta: float) -> void:
	if player_ref == null:
		state = State.PATROL
		return
	var to_player := player_ref.global_position - global_position
	var dist := to_player.length()
	if dist > 26.0:
		state = State.PATROL
		return

	var attack_range := 9.5 if is_ranged else 2.35
	if dist <= attack_range and attack_cooldown <= 0.0:
		_face_player()
		state = State.TELEGRAPH
		state_timer = 0.48
		_play_anim("Telegraph", true)
		return

	var move_dir := Vector3(to_player.x, 0.0, to_player.z).normalized()
	if nav_agent and nav_agent.is_inside_tree():
		nav_agent.target_position = player_ref.global_position
		if not nav_agent.is_navigation_finished():
			var next_pt := nav_agent.get_next_path_position()
			var nav_vec := next_pt - global_position
			nav_vec.y = 0.0
			if nav_vec.length_squared() > 0.02:
				move_dir = nav_vec.normalized()

	velocity.x = move_dir.x * move_speed
	velocity.z = move_dir.z * move_speed
	model_pivot.rotation.y = lerp_angle(model_pivot.rotation.y, atan2(move_dir.x, move_dir.z), clampf(delta * 10.0, 0.0, 1.0))
	_play_anim("Run" if dist > 5.0 else "Walk")


func _face_player() -> void:
	if player_ref:
		var d := player_ref.global_position - global_position
		model_pivot.rotation.y = atan2(d.x, d.z)


func _execute_attack() -> void:
	state = State.ATTACK
	state_timer = 0.42
	attack_cooldown = 1.45 if is_ranged else 1.15
	_face_player()
	_play_anim("Attack1", true)

	var fwd := Vector3(sin(model_pivot.rotation.y), 0.0, cos(model_pivot.rotation.y)).normalized()
	var info := DamageInfo.new()
	info.attacker = self
	info.amount = atk_damage
	info.stagger_damage = 16.0
	info.knockback = fwd * 4.5

	if is_ranged:
		var proj := CombatProjectile.new()
		proj.setup(global_position + Vector3(0, 1.2, 0) + fwd * 0.8, fwd, info, Color(0.95, 0.25, 0.45), 14.0, 32)
		get_parent().add_child(proj)
	else:
		velocity.x = fwd.x * 5.0
		velocity.z = fwd.z * 5.0
		if hitbox:
			hitbox.activate(info, 0.24)


func receive_damage(info: DamageInfo) -> void:
	if dead or info == null:
		return

	# Reactive dodge or block when idle/chasing
	if state == State.CHASE and not info.is_heavy:
		if randf() < dodge_chance:
			state = State.DODGE
			state_timer = 0.28
			var side := Vector3(cos(model_pivot.rotation.y), 0.0, -sin(model_pivot.rotation.y)) * (1.0 if randf() > 0.5 else -1.0)
			velocity.x = side.x * 10.0
			velocity.z = side.z * 10.0
			_play_anim("Dodge", true)
			return
		elif randf() < block_chance:
			var reduced := maxf(1.0, info.amount * 0.30)
			_apply_raw_damage(reduced, false, Color(0.7, 0.8, 1.0))
			AudioManager.play_sfx("parry_clang")
			return

	_apply_raw_damage(info.amount, info.is_crit, Color(1.0, 0.9, 0.3) if info.is_crit else Color(1.0, 1.0, 1.0))

	if info.bleed_damage > 0.0:
		bleed_timer = 3.6
		bleed_dps = info.bleed_damage * 0.4

	velocity += info.knockback
	if info.launch_velocity > 0.0:
		velocity.y = info.launch_velocity

	stagger += info.stagger_damage
	if stagger >= max_stagger:
		state = State.STAGGER
		state_timer = 1.65
		_play_anim("Hit", true)
		GameEvents.damage_dealt.emit(global_position + Vector3(0, 2.2, 0), 0, true, false, LocalizationManager.t("GUARD_BREAK"))
	elif state != State.ATTACK:
		_play_anim("Hit", true)

	VfxFactory.spawn_impact_burst(get_parent(), info.hit_pos if info.hit_pos != Vector3.ZERO else global_position + Vector3(0, 1.0, 0), Color(1.0, 0.3, 0.45), 1.2 if info.is_crit else 0.8)
	AudioManager.play_sfx("hit_impact")


func apply_parry_stagger(amount: float) -> void:
	stagger += amount
	state = State.STAGGER
	state_timer = 1.8
	_play_anim("Hit", true)


func _apply_raw_damage(dmg: float, is_crit: bool, _col: Color) -> void:
	hp = maxf(0.0, hp - dmg)
	GameEvents.damage_dealt.emit(global_position + Vector3(0, 1.9, 0), int(round(dmg)), is_crit, false, "")
	if hp <= 0.0:
		_die()


func _update_hp_bar() -> void:
	if hp_bar_3d:
		var ratio := clampf(hp / maxf(max_hp, 1.0), 0.0, 1.0)
		hp_bar_3d.scale.x = maxf(0.01, ratio)
		hp_bar_3d.visible = hp < max_hp and not dead


func _die() -> void:
	if dead:
		return
	dead = true
	state = State.DEAD
	if hitbox:
		hitbox.deactivate()
	if hurtbox:
		hurtbox.set_deferred("monitorable", false)
	_play_anim("Death", true)
	AudioManager.play_sfx("enemy_death")

	var edef: Dictionary = DataRegistry.enemies.get(enemy_id, DataRegistry.enemies["ash_ghoul"])
	GameState.add_xp(int(edef.get("xp", 35)))
	GameState.gold += int(edef.get("gold", 25))
	if randf() < (0.45 if is_elite else 0.18):
		GameState.add_item("con_crimson_elixir", 1)
	if is_elite:
		GameState.add_item("mat_eclipse_ore", 1)
		if randf() < 0.5:
			GameState.add_item("mat_crimson_rose", 1)
	GameState.register_enemy_kill(enemy_id, is_elite, false)
	GameEvents.enemy_killed.emit(enemy_id, is_elite, false)

	var tw := create_tween()
	tw.tween_interval(1.1)
	tw.tween_callback(queue_free)
