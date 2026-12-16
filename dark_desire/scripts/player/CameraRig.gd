class_name CameraRig
extends Node3D

@export var target_path: NodePath
@export var follow_speed: float = 14.0
@export var min_pitch: float = -55.0
@export var max_pitch: float = 35.0

var yaw: float = 0.0
var pitch: float = -18.0
var trauma: float = 0.0
var hitstop_timer: float = 0.0
var locked_target: Node3D = null

@onready var spring_arm: SpringArm3D = $SpringArm3D
@onready var camera: Camera3D = $SpringArm3D/Camera3D


func _ready() -> void:
	top_level = true
	if spring_arm:
		spring_arm.spring_length = 4.6


func _unhandled_input(event: InputEvent) -> void:
	if Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
		return
	if event is InputEventMouseMotion:
		var sens := SettingsManager.mouse_sensitivity
		yaw -= event.relative.x * sens * 0.65
		pitch = clampf(pitch - event.relative.y * sens * 0.55, min_pitch, max_pitch)


func add_shake(amount: float) -> void:
	var eff := 0.4 if SettingsManager.effects_quality == 0 else 1.0
	trauma = clampf(trauma + amount * eff, 0.0, 1.0)


func trigger_hitstop(duration: float = 0.045) -> void:
	if OS.has_feature("headless"):
		return
	hitstop_timer = maxf(hitstop_timer, duration)
	Engine.time_scale = 0.08


func _process(delta: float) -> void:
	if hitstop_timer > 0.0:
		hitstop_timer -= delta / maxf(Engine.time_scale, 0.01)
		if hitstop_timer <= 0.0:
			Engine.time_scale = 1.0

	var target := get_node_or_null(target_path) as Node3D
	if target:
		var desired_pos := target.global_position + Vector3(0.0, 1.45, 0.0)
		global_position = global_position.lerp(desired_pos, clampf(follow_speed * delta, 0.0, 1.0))

	if is_instance_valid(locked_target):
		var to_enemy := locked_target.global_position - global_position
		var target_yaw := rad_to_deg(atan2(-to_enemy.x, -to_enemy.z))
		yaw = lerp_angle(deg_to_rad(yaw), deg_to_rad(target_yaw), clampf(delta * 8.0, 0.0, 1.0))
		yaw = rad_to_deg(yaw)

	rotation_degrees = Vector3(pitch, yaw, 0.0)

	if camera:
		if trauma > 0.0:
			var shake_mag := trauma * trauma * 0.28
			camera.h_offset = randf_range(-shake_mag, shake_mag)
			camera.v_offset = randf_range(-shake_mag, shake_mag)
			trauma = maxf(0.0, trauma - delta * 2.6)
		else:
			camera.h_offset = 0.0
			camera.v_offset = 0.0


func get_cam_forward_xz() -> Vector3:
	var fwd := -global_transform.basis.z
	fwd.y = 0.0
	return fwd.normalized() if fwd.length_squared() > 0.001 else Vector3.FORWARD


func get_cam_right_xz() -> Vector3:
	var rt := global_transform.basis.x
	rt.y = 0.0
	return rt.normalized() if rt.length_squared() > 0.001 else Vector3.RIGHT
