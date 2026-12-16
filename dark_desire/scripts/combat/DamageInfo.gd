class_name DamageInfo
extends RefCounted

var attacker: Node3D = null
var amount: float = 20.0
var stagger_damage: float = 15.0
var knockback: Vector3 = Vector3.ZERO
var launch_velocity: float = 0.0
var is_heavy: bool = false
var is_unblockable: bool = false
var bleed_damage: float = 0.0
var hit_pos: Vector3 = Vector3.ZERO
var is_crit: bool = false
