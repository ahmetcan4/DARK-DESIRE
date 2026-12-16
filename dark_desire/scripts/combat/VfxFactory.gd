class_name VfxFactory
extends Node


static func spawn_impact_burst(parent: Node, pos: Vector3, color: Color, scale_mult: float = 1.0) -> void:
	if parent == null or OS.has_feature("headless"):
		return
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.25 * scale_mult
	torus.outer_radius = 0.45 * scale_mult
	ring.mesh = torus
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 2.5
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = mat
	parent.add_child(ring)
	ring.global_position = pos
	ring.rotation = Vector3(randf_range(-0.6, 0.6), randf_range(0, TAU), randf_range(-0.6, 0.6))

	var tw := ring.create_tween()
	tw.set_parallel(true)
	tw.tween_property(ring, "scale", Vector3.ONE * (2.6 * scale_mult), 0.22)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.22)
	tw.chain().tween_callback(ring.queue_free)


static func spawn_slash_arc(parent: Node, pos: Vector3, yaw: float, color: Color, heavy: bool = false) -> void:
	if parent == null or OS.has_feature("headless"):
		return
	var arc := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	var rad := 2.2 if heavy else 1.55
	cyl.top_radius = rad
	cyl.bottom_radius = rad * 0.72
	cyl.height = 0.08
	cyl.radial_segments = 16
	arc.mesh = cyl
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color.r, color.g, color.b, 0.78)
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 2.2
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	arc.material_override = mat
	parent.add_child(arc)
	arc.global_position = pos + Vector3(0, 1.05, 0)
	arc.rotation = Vector3(randf_range(-0.35, 0.35), yaw, randf_range(-0.4, 0.4))

	var tw := arc.create_tween()
	tw.set_parallel(true)
	tw.tween_property(arc, "scale", Vector3(1.4, 1.0, 1.4), 0.18)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.18)
	tw.chain().tween_callback(arc.queue_free)


static func spawn_telegraph_ring(parent: Node, pos: Vector3, radius: float, duration: float, color: Color = Color(1.0, 0.15, 0.25)) -> void:
	if parent == null or OS.has_feature("headless"):
		return
	var disc := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = 0.04
	disc.mesh = cyl
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color.r, color.g, color.b, 0.32)
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 1.6
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	disc.material_override = mat
	parent.add_child(disc)
	disc.global_position = Vector3(pos.x, pos.y + 0.06, pos.z)
	disc.scale = Vector3(0.2, 1.0, 0.2)

	var tw := disc.create_tween()
	tw.tween_property(disc, "scale", Vector3.ONE, duration)
	tw.tween_callback(disc.queue_free)
