class_name Hurtbox
extends Area3D

@export var owner_actor: Node3D = null


func _ready() -> void:
	if owner_actor == null:
		owner_actor = get_parent() as Node3D


func take_hit(info: DamageInfo) -> void:
	if owner_actor and owner_actor.has_method("receive_damage"):
		owner_actor.receive_damage(info)
