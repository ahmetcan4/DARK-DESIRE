class_name CombatProjectile
extends Area3D

var direction: Vector3 = Vector3.FORWARD
var speed: float = 18.0
var lifetime: float = 2.5
var damage_info: DamageInfo = null
var color: Color = Color(0.4, 0.85, 1.0)
var hit_mask: int = 16
var spawn_pos: Vector3 = Vector3.ZERO


func setup(pos: Vector3, dir: Vector3, info: DamageInfo, col: Color, spd: float = 18.0, mask_bits: int = 32) -> void:
	spawn_pos = pos
	direction = dir.normalized()
	damage_info = info
	color = col
	speed = spd
	hit_mask = mask_bits


func _ready() -> void:
	global_position = spawn_pos
	collision_layer = 0
	collision_mask = hit_mask
	monitoring = true
	monitorable = false

	var shape := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 0.45
	shape.shape = sph
	add_child(shape)

	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.28
	sm.height = 0.56
	mi.mesh = sm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 2.4
	mi.material_override = mat
	add_child(mi)

	area_entered.connect(_on_area_entered)


func _physics_process(delta: float) -> void:
	global_position += direction * speed * delta
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()


func _on_area_entered(area: Area3D) -> void:
	if area is Hurtbox:
		var hb := area as Hurtbox
		if hb.owner_actor and damage_info and hb.owner_actor != damage_info.attacker:
			var att := damage_info.attacker
			if att and ((att.is_in_group("player") and hb.owner_actor.is_in_group("player")) or (att.is_in_group("enemies") and hb.owner_actor.is_in_group("enemies"))):
				return
			damage_info.hit_pos = global_position
			hb.take_hit(damage_info)
			queue_free()
