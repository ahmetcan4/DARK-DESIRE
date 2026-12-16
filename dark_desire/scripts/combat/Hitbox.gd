class_name Hitbox
extends Area3D

signal hit_landed(hurtbox: Area3D, info: DamageInfo)

var current_damage: DamageInfo = null
var hit_targets: Array[Node] = []
var active_timer: float = 0.0


func _ready() -> void:
	monitoring = false
	monitorable = false
	area_entered.connect(_on_area_entered)


func _physics_process(delta: float) -> void:
	if active_timer > 0.0:
		active_timer -= delta
		if active_timer <= 0.0:
			deactivate()


func activate(info: DamageInfo, duration: float = 0.20) -> void:
	current_damage = info
	hit_targets.clear()
	active_timer = duration
	monitoring = true
	# Also check immediate overlaps in case enemy is already inside hitbox
	call_deferred("_check_immediate_overlaps")


func _check_immediate_overlaps() -> void:
	if not monitoring or current_damage == null:
		return
	for a in get_overlapping_areas():
		_on_area_entered(a)


func deactivate() -> void:
	monitoring = false
	active_timer = 0.0
	hit_targets.clear()


func _same_team(a: Node, b: Node) -> bool:
	if a == null or b == null:
		return false
	if a.is_in_group("player") and b.is_in_group("player"):
		return true
	if a.is_in_group("enemies") and b.is_in_group("enemies"):
		return true
	return false


func _on_area_entered(area: Area3D) -> void:
	if not monitoring or current_damage == null:
		return
	if not (area is Hurtbox):
		return
	var hb := area as Hurtbox
	if hb.owner_actor == null or hb.owner_actor == current_damage.attacker:
		return
	if _same_team(current_damage.attacker, hb.owner_actor):
		return
	if hb.owner_actor in hit_targets:
		return
	hit_targets.append(hb.owner_actor)
	var info_copy := DamageInfo.new()
	info_copy.attacker = current_damage.attacker
	info_copy.amount = current_damage.amount
	info_copy.stagger_damage = current_damage.stagger_damage
	info_copy.knockback = current_damage.knockback
	info_copy.launch_velocity = current_damage.launch_velocity
	info_copy.is_heavy = current_damage.is_heavy
	info_copy.is_unblockable = current_damage.is_unblockable
	info_copy.bleed_damage = current_damage.bleed_damage
	info_copy.is_crit = current_damage.is_crit
	info_copy.hit_pos = hb.global_position
	hb.take_hit(info_copy)
	hit_landed.emit(hb, info_copy)
