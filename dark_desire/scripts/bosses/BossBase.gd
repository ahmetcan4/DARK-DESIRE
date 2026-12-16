class_name BossBase
extends CharacterBody3D

const GRAVITY := 24.0

@export var boss_id: String = "boss_malakor"

enum BossState { DORMANT, CHASE, TELEGRAPH, ATTACK, RECOVER, STAGGER, DEAD }

var state: BossState = BossState.DORMANT
var state_timer: float = 0.0
var hp: float = 720.0
var max_hp: float = 720.0
var stagger: float = 0.0
var max_stagger: float = 160.0
var atk_damage: float = 28.0
var move_speed: float = 4.2
var phase: int = 1
var next_pattern: int = 0 # 0=Cleave, 1=AoE Slam, 2=Barrage/Dash
var dead: bool = false
var encounter_active: bool = false
var attack_cooldown: float = 0.8

var player_ref: Node3D = null
var model_node: Node3D = null
var anim_player: AnimationPlayer = null

@onready var model_pivot: Node3D = $ModelPivot
@onready var nav_agent: NavigationAgent3D = $NavigationAgent3D
@onready var hitbox: Hitbox = $ModelPivot/Hitbox
@onready var hurtbox: Hurtbox = $Hurtbox


func setup_boss(bid: String) -> void:
	boss_id = bid


func _ready() -> void:
	add_to_group("enemies")
	add_to_group("bosses")
	hurtbox.owner_actor = self
	_apply_definition()


func _apply_definition() -> void:
	var bdef: Dictionary = DataRegistry.bosses.get(boss_id, DataRegistry.bosses["boss_malakor"])
	var ng_mult := 1.0 + GameState.ng_plus_cycle * 0.5
	max_hp = float(bdef["hp"]) * ng_mult
	hp = max_hp
	max_stagger = float(bdef["stagger"]) * ng_mult
	atk_damage = float(bdef["atk"]) * ng_mult
	move_speed = float(bdef["speed"])

	if model_node:
		model_node.queue_free()
	var path := String(bdef.get("model", ""))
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
	if anim_player and anim_player.has_animation(anim_name):
		if force or anim_player.current_animation != anim_name:
			anim_player.play(anim_name, 0.1)


func _physics_process(delta: float) -> void:
	if dead:
		return
	if not is_on_floor():
		velocity.y -= GRAVITY * delta

	if player_ref == null or not is_instance_valid(player_ref):
		player_ref = get_tree().get_first_node_in_group("player") as Node3D

	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	state_timer = maxf(0.0, state_timer - delta)

	if state == BossState.DORMANT:
		if player_ref and global_position.distance_to(player_ref.global_position) <= 18.0:
			_start_encounter()
		move_and_slide()
		return

	match state:
		BossState.CHASE:
			_process_chase(delta)
		BossState.TELEGRAPH:
			velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
			if state_timer <= 0.0:
				_execute_pattern()
		BossState.ATTACK:
			if state_timer <= 0.0:
				state = BossState.RECOVER
				state_timer = 0.70 if phase == 1 else 0.45
		BossState.RECOVER:
			velocity.x = move_toward(velocity.x, 0.0, 18.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 18.0 * delta)
			if state_timer <= 0.0:
				state = BossState.CHASE
		BossState.STAGGER:
			velocity.x = move_toward(velocity.x, 0.0, 16.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 16.0 * delta)
			if state_timer <= 0.0:
				stagger = 0.0
				state = BossState.CHASE
				_emit_boss_vitals()

	move_and_slide()


func _start_encounter() -> void:
	encounter_active = true
	state = BossState.CHASE
	AudioManager.play_bgm("boss")
	var bdef: Dictionary = DataRegistry.bosses.get(boss_id, DataRegistry.bosses["boss_malakor"])
	GameEvents.boss_encounter_started.emit(boss_id, LocalizationManager.pick(bdef, "name"), max_hp, max_stagger)
	_emit_boss_vitals()


func _process_chase(delta: float) -> void:
	if player_ref == null:
		return
	var to_p := player_ref.global_position - global_position
	var dist := to_p.length()

	if attack_cooldown <= 0.0 and dist <= (11.0 if next_pattern == 2 else 3.8):
		_begin_telegraph()
		return

	var move_dir := Vector3(to_p.x, 0.0, to_p.z).normalized()
	if nav_agent and nav_agent.is_inside_tree():
		nav_agent.target_position = player_ref.global_position
		if not nav_agent.is_navigation_finished():
			var np := nav_agent.get_next_path_position()
			var nv := np - global_position
			nv.y = 0.0
			if nv.length_squared() > 0.02:
				move_dir = nv.normalized()

	var spd := move_speed * (1.2 if phase >= 2 else 1.0)
	velocity.x = move_dir.x * spd
	velocity.z = move_dir.z * spd
	model_pivot.rotation.y = lerp_angle(model_pivot.rotation.y, atan2(move_dir.x, move_dir.z), clampf(delta * 8.0, 0.0, 1.0))
	_play_anim("Walk")


func _begin_telegraph() -> void:
	state = BossState.TELEGRAPH
	if player_ref:
		var d := player_ref.global_position - global_position
		model_pivot.rotation.y = atan2(d.x, d.z)
	state_timer = 0.72 if phase == 1 else 0.55
	_play_anim("Telegraph", true)
	var bdef: Dictionary = DataRegistry.bosses.get(boss_id, DataRegistry.bosses["boss_malakor"])
	var col: Color = bdef.get("accent", Color(1.0, 0.2, 0.3))
	if next_pattern == 1:
		VfxFactory.spawn_telegraph_ring(get_parent(), global_position, 5.2, state_timer, col)


func _execute_pattern() -> void:
	state = BossState.ATTACK
	state_timer = 0.52
	attack_cooldown = 1.6 if phase == 1 else 1.1
	var fwd := Vector3(sin(model_pivot.rotation.y), 0.0, cos(model_pivot.rotation.y)).normalized()
	var bdef: Dictionary = DataRegistry.bosses.get(boss_id, DataRegistry.bosses["boss_malakor"])
	var col: Color = bdef.get("accent", Color(1.0, 0.2, 0.3))

	if next_pattern == 0:
		# Heavy Weapon Cleave
		_play_anim("HeavyAttack", true)
		velocity.x = fwd.x * 7.5
		velocity.z = fwd.z * 7.5
		var info := DamageInfo.new()
		info.attacker = self
		info.amount = atk_damage * (1.15 if phase >= 2 else 1.0)
		info.stagger_damage = 25.0
		info.knockback = fwd * 7.0
		info.is_heavy = true
		if hitbox:
			hitbox.activate(info, 0.28)
		AudioManager.play_sfx("slash_heavy")
	elif next_pattern == 1:
		# Unblockable Ground Shockwave Ring
		_play_anim("Special", true)
		VfxFactory.spawn_impact_burst(get_parent(), global_position + Vector3(0, 0.5, 0), col, 2.2)
		AudioManager.play_sfx("ultimate_burst")
		if player_ref and global_position.distance_to(player_ref.global_position) <= 5.2:
			var info := DamageInfo.new()
			info.attacker = self
			info.amount = atk_damage * 1.35
			info.is_unblockable = true
			info.knockback = (player_ref.global_position - global_position).normalized() * 9.0
			player_ref.receive_damage(info)
	else:
		# Multi-Projectile Arcane/Demonic Fan Barrage
		_play_anim("Attack3", true)
		AudioManager.play_sfx("magic_cast")
		var fan := [-0.32, 0.0, 0.32] if phase == 1 else [-0.45, -0.22, 0.0, 0.22, 0.45]
		for ang in fan:
			var dir := fwd.rotated(Vector3.UP, ang)
			var info := DamageInfo.new()
			info.attacker = self
			info.amount = atk_damage * 0.85
			info.knockback = dir * 4.5
			var proj := CombatProjectile.new()
			proj.setup(global_position + Vector3(0, 1.4, 0) + dir * 1.2, dir, info, col, 15.0, 32)
			get_parent().add_child(proj)

	next_pattern = (next_pattern + 1) % 3


func receive_damage(info: DamageInfo) -> void:
	if dead or info == null:
		return
	if not encounter_active:
		_start_encounter()

	var mult := 1.35 if state == BossState.STAGGER else 1.0
	var dmg := info.amount * mult
	hp = maxf(0.0, hp - dmg)
	stagger += info.stagger_damage

	GameEvents.damage_dealt.emit(global_position + Vector3(0, 2.4, 0), int(round(dmg)), info.is_crit, false, "")
	VfxFactory.spawn_impact_burst(get_parent(), info.hit_pos if info.hit_pos != Vector3.ZERO else global_position + Vector3(0, 1.4, 0), Color(1.0, 0.3, 0.5), 1.3)
	AudioManager.play_sfx("hit_impact")

	# Phase transitions
	if hp <= max_hp * 0.60 and phase == 1:
		phase = 2
		VfxFactory.spawn_impact_burst(get_parent(), global_position + Vector3(0, 1.5, 0), Color(1.0, 0.2, 0.4), 2.8)
		GameEvents.notification_pushed.emit("PHASE 2", LocalizationManager.pick(DataRegistry.bosses[boss_id], "name"), Color(1.0, 0.35, 0.25))
	elif hp <= max_hp * 0.30 and phase == 2:
		phase = 3
		VfxFactory.spawn_impact_burst(get_parent(), global_position + Vector3(0, 1.5, 0), Color(0.9, 0.1, 0.9), 3.2)
		GameEvents.notification_pushed.emit("FINAL PHASE", LocalizationManager.pick(DataRegistry.bosses[boss_id], "name"), Color(1.0, 0.2, 0.8))

	if stagger >= max_stagger and state != BossState.STAGGER:
		state = BossState.STAGGER
		state_timer = 2.4
		_play_anim("Hit", true)
		GameEvents.damage_dealt.emit(global_position + Vector3(0, 2.8, 0), 0, true, false, LocalizationManager.t("GUARD_BREAK"))

	_emit_boss_vitals()
	if hp <= 0.0:
		_die()


func apply_parry_stagger(amount: float) -> void:
	stagger += amount * 1.4
	if stagger >= max_stagger:
		state = BossState.STAGGER
		state_timer = 2.4
		_play_anim("Hit", true)
	_emit_boss_vitals()


func _emit_boss_vitals() -> void:
	GameEvents.boss_vitals_changed.emit(hp, max_hp, stagger, max_stagger, phase)


func _die() -> void:
	if dead:
		return
	dead = true
	state = BossState.DEAD
	if hitbox:
		hitbox.deactivate()
	if hurtbox:
		hurtbox.set_deferred("monitorable", false)
	_play_anim("Death", true)
	AudioManager.play_sfx("ultimate_burst")

	var bdef: Dictionary = DataRegistry.bosses.get(boss_id, DataRegistry.bosses["boss_malakor"])
	GameState.add_xp(int(bdef.get("xp", 400)))
	GameState.gold += int(bdef.get("gold", 300))
	GameState.add_item("mat_eclipse_ore", 2)
	GameState.add_item("mat_crimson_rose", 1)
	GameState.register_enemy_kill(boss_id, false, true)
	GameEvents.enemy_killed.emit(boss_id, false, true)
	GameEvents.boss_defeated.emit(boss_id)

	var tw := create_tween()
	tw.tween_interval(1.6)
	tw.tween_callback(queue_free)
