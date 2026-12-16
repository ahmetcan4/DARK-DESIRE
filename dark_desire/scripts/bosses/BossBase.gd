class_name BossBase
extends CharacterBody3D

const GRAVITY := 24.0
const ENEMY_SCENE := preload("res://scenes/enemies/Enemy.tscn")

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
var next_pattern: int = 0
var dead: bool = false
var encounter_active: bool = false
var attack_cooldown: float = 0.8
var charge_velocity: Vector3 = Vector3.ZERO
var targeted_aoe_positions: Array[Vector3] = []
var active_summons: int = 0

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
		if player_ref and global_position.distance_to(player_ref.global_position) <= 19.0:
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
			if charge_velocity.length_squared() > 0.1:
				velocity.x = charge_velocity.x
				velocity.z = charge_velocity.z
			if state_timer <= 0.0:
				charge_velocity = Vector3.ZERO
				state = BossState.RECOVER
				state_timer = 0.68 if phase == 1 else 0.44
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


func _preferred_attack_range() -> float:
	if boss_id == "boss_vaelora":
		return 13.0
	if boss_id == "boss_azrael" and next_pattern >= 1:
		return 14.0
	if boss_id == "boss_kaelthar" and next_pattern == 1:
		return 13.0
	if boss_id == "boss_malakor" and next_pattern == 1:
		return 12.0
	if boss_id == "boss_morwen" and next_pattern >= 1:
		return 11.5
	return 3.8


func _process_chase(delta: float) -> void:
	if player_ref == null:
		return
	var to_p := player_ref.global_position - global_position
	var dist := to_p.length()

	if attack_cooldown <= 0.0 and dist <= _preferred_attack_range():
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

	var spd := move_speed * (1.22 if phase >= 2 else 1.0)
	velocity.x = move_dir.x * spd
	velocity.z = move_dir.z * spd
	model_pivot.rotation.y = lerp_angle(model_pivot.rotation.y, atan2(move_dir.x, move_dir.z), clampf(delta * 8.0, 0.0, 1.0))
	_play_anim("Walk")


func _begin_telegraph() -> void:
	state = BossState.TELEGRAPH
	targeted_aoe_positions.clear()
	if player_ref:
		var d := player_ref.global_position - global_position
		model_pivot.rotation.y = atan2(d.x, d.z)
	state_timer = 0.68 if phase == 1 else 0.52
	_play_anim("Telegraph", true)

	var bdef: Dictionary = DataRegistry.bosses.get(boss_id, DataRegistry.bosses["boss_malakor"])
	var col: Color = bdef.get("accent", Color(1.0, 0.2, 0.3))

	# Boss-specific telegraph visuals
	if boss_id == "boss_malakor" and next_pattern == 2:
		VfxFactory.spawn_telegraph_ring(get_parent(), global_position, 5.6, state_timer, col)
	elif boss_id == "boss_vaelora" and next_pattern == 1:
		VfxFactory.spawn_telegraph_ring(get_parent(), global_position, 6.0, state_timer, col)
	elif boss_id == "boss_morwen" and next_pattern == 1 and player_ref:
		targeted_aoe_positions.append(player_ref.global_position)
		VfxFactory.spawn_telegraph_ring(get_parent(), player_ref.global_position, 3.8, state_timer, col)
	elif boss_id == "boss_kaelthar" and next_pattern == 2:
		VfxFactory.spawn_telegraph_ring(get_parent(), global_position, 4.8, state_timer, col)
	elif boss_id == "boss_azrael" and next_pattern == 1 and player_ref:
		var offsets: Array[Vector3] = [Vector3.ZERO, Vector3(3.2, 0, -2.2), Vector3(-3.2, 0, 2.2)]
		for idx_o in range(2 if phase == 1 else 3):
			var p: Vector3 = player_ref.global_position + offsets[idx_o]
			targeted_aoe_positions.append(p)
			VfxFactory.spawn_telegraph_ring(get_parent(), p, 3.6, state_timer, col)


func _execute_pattern() -> void:
	state = BossState.ATTACK
	state_timer = 0.52
	attack_cooldown = 1.55 if phase == 1 else 1.05
	var fwd := Vector3(sin(model_pivot.rotation.y), 0.0, cos(model_pivot.rotation.y)).normalized()
	var bdef: Dictionary = DataRegistry.bosses.get(boss_id, DataRegistry.bosses["boss_malakor"])
	var col: Color = bdef.get("accent", Color(1.0, 0.2, 0.3))

	match boss_id:
		"boss_malakor":
			_pattern_malakor(fwd, col)
		"boss_vaelora":
			_pattern_vaelora(fwd, col)
		"boss_morwen":
			_pattern_morwen(fwd, col)
		"boss_kaelthar":
			_pattern_kaelthar(fwd, col)
		_:
			_pattern_azrael(fwd, col)

	next_pattern = (next_pattern + 1) % 3


func _pattern_malakor(fwd: Vector3, col: Color) -> void:
	if next_pattern == 0:
		_melee_cleave(fwd, 1.0, 7.0)
	elif next_pattern == 1:
		# Bull Charge Rush
		_play_anim("Run", true)
		state_timer = 0.58
		charge_velocity = fwd * 14.5
		var info := _make_dmg(atk_damage * 1.2, 30.0, fwd * 9.0, true, false)
		if hitbox:
			hitbox.activate(info, 0.52)
		AudioManager.play_sfx("slash_heavy")
	else:
		# Seismic Triple Slam
		_aoe_blast(global_position, 5.6, atk_damage * 1.35, true, col)


func _pattern_vaelora(fwd: Vector3, col: Color) -> void:
	if next_pattern == 0:
		# Blink back if player is close + 5-orb Radiant Fan
		if player_ref and global_position.distance_to(player_ref.global_position) < 4.5:
			global_position -= fwd * 5.0
		_fire_fan(fwd, [-0.5, -0.25, 0.0, 0.25, 0.5], 0.85, col, 15.0)
	elif next_pattern == 1:
		_aoe_blast(global_position, 6.0, atk_damage * 1.25, true, col)
	else:
		# Summon Void Wisp minion in Phase 2+ or spiral orbs
		if phase >= 2 and active_summons < 2:
			active_summons += 1
			var minion := ENEMY_SCENE.instantiate() as EnemyBase
			minion.setup_enemy("void_wisp")
			minion.position = global_position + Vector3(randf_range(-3.0, 3.0), 0.0, randf_range(-3.0, 3.0))
			minion.tree_exited.connect(func(): active_summons = maxi(0, active_summons - 1))
			get_parent().add_child(minion)
		_fire_fan(fwd, [-0.35, 0.0, 0.35], 0.95, col, 17.0)


func _pattern_morwen(fwd: Vector3, col: Color) -> void:
	if next_pattern == 0:
		# Shadow Ambush Dash
		_play_anim("Dodge", true)
		if player_ref:
			var behind := player_ref.global_position - fwd * 2.2
			global_position = Vector3(behind.x, global_position.y, behind.z)
			var d := player_ref.global_position - global_position
			model_pivot.rotation.y = atan2(d.x, d.z)
			fwd = Vector3(sin(model_pivot.rotation.y), 0.0, cos(model_pivot.rotation.y)).normalized()
		_melee_cleave(fwd, 1.15, 6.0)
	elif next_pattern == 1:
		# Targeted Thorn Eruption
		_play_anim("Special", true)
		for pos in targeted_aoe_positions:
			_aoe_blast(pos, 3.8, atk_damage * 1.3, true, col)
	else:
		_fire_fan(fwd, [-0.4, -0.15, 0.15, 0.4], 0.85, col, 18.0)


func _pattern_kaelthar(fwd: Vector3, col: Color) -> void:
	if next_pattern == 0:
		_melee_cleave(fwd, 1.15, 8.0)
	elif next_pattern == 1:
		# Frost Chain Pull
		_play_anim("Special", true)
		if player_ref:
			var d := global_position - player_ref.global_position
			if d.length() > 3.5:
				player_ref.global_position += d.normalized() * minf(d.length() - 2.2, 5.5)
				VfxFactory.spawn_impact_burst(get_parent(), player_ref.global_position + Vector3(0, 1.0, 0), col, 1.4)
		_melee_cleave(fwd, 1.0, 4.0)
	else:
		# Iron Whirlwind Spin
		_play_anim("Attack3", true)
		_aoe_blast(global_position, 4.8, atk_damage * 1.35, false, col)


func _pattern_azrael(fwd: Vector3, col: Color) -> void:
	if next_pattern == 0:
		_melee_cleave(fwd, 1.25, 8.5)
	elif next_pattern == 1:
		# Multi-Meteor Eclipse Rain
		_play_anim("Ultimate", true)
		for pos in targeted_aoe_positions:
			_aoe_blast(pos, 3.6, atk_damage * 1.35, true, col)
	else:
		_fire_fan(fwd, [-0.55, -0.28, 0.0, 0.28, 0.55], 0.95, col, 18.0)
		if phase >= 2:
			_aoe_blast(global_position, 4.2, atk_damage * 1.1, false, col)


func _make_dmg(amt: float, stag: float, kb: Vector3, heavy: bool, unblockable: bool) -> DamageInfo:
	var info := DamageInfo.new()
	info.attacker = self
	info.amount = amt
	info.stagger_damage = stag
	info.knockback = kb
	info.is_heavy = heavy
	info.is_unblockable = unblockable
	return info


func _melee_cleave(fwd: Vector3, mult: float, kb_mag: float) -> void:
	_play_anim("HeavyAttack", true)
	velocity.x = fwd.x * 7.5
	velocity.z = fwd.z * 7.5
	var info := _make_dmg(atk_damage * mult * (1.15 if phase >= 2 else 1.0), 26.0, fwd * kb_mag, true, false)
	if hitbox:
		hitbox.activate(info, 0.28)
	AudioManager.play_sfx("slash_heavy")


func _aoe_blast(center: Vector3, radius: float, dmg: float, unblockable: bool, col: Color) -> void:
	_play_anim("Special", true)
	VfxFactory.spawn_impact_burst(get_parent(), center + Vector3(0, 0.5, 0), col, radius * 0.42)
	AudioManager.play_sfx("ultimate_burst")
	if player_ref and center.distance_to(player_ref.global_position) <= radius:
		var kb := (player_ref.global_position - center).normalized() * 8.5
		player_ref.receive_damage(_make_dmg(dmg, 28.0, kb, true, unblockable))


func _fire_fan(fwd: Vector3, angles: Array, mult: float, col: Color, spd: float) -> void:
	_play_anim("Attack3", true)
	AudioManager.play_sfx("magic_cast")
	for ang in angles:
		var dir := fwd.rotated(Vector3.UP, float(ang))
		var info := _make_dmg(atk_damage * mult, 18.0, dir * 4.5, false, false)
		var proj := CombatProjectile.new()
		proj.setup(global_position + Vector3(0, 1.4, 0) + dir * 1.2, dir, info, col, spd, 32)
		get_parent().add_child(proj)


func receive_damage(info: DamageInfo) -> void:
	if dead or info == null:
		return
	if not encounter_active:
		_start_encounter()

	var mult := 1.40 if state == BossState.STAGGER else (0.75 if (boss_id == "boss_kaelthar" and phase >= 2) else 1.0)
	var dmg := info.amount * mult
	hp = maxf(0.0, hp - dmg)
	stagger += info.stagger_damage

	GameEvents.damage_dealt.emit(global_position + Vector3(0, 2.4, 0), int(round(dmg)), info.is_crit, false, "")
	VfxFactory.spawn_impact_burst(get_parent(), info.hit_pos if info.hit_pos != Vector3.ZERO else global_position + Vector3(0, 1.4, 0), Color(1.0, 0.3, 0.5), 1.3)
	AudioManager.play_sfx("hit_impact")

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
		charge_velocity = Vector3.ZERO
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
		charge_velocity = Vector3.ZERO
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
	charge_velocity = Vector3.ZERO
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
	tw.tween_interval(1.5)
	tw.tween_callback(queue_free)
