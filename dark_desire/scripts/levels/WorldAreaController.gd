extends Node3D

const PLAYER_SCENE := preload("res://scenes/player/Player.tscn")
const ENEMY_SCENE := preload("res://scenes/enemies/Enemy.tscn")
const BOSS_SCENE := preload("res://scenes/bosses/Boss.tscn")

var player: PlayerController = null
var boss_rush_index: int = 0
var rush_transitioning: bool = false
const BOSS_RUSH_ORDER := ["boss_malakor", "boss_vaelora", "boss_morwen", "boss_kaelthar", "boss_azrael"]

const FLOOR_TEXTURES := {
	"hub": "res://assets/materials/floor_hub.png",
	"dark_city": "res://assets/materials/floor_city.png",
	"ancient_temple": "res://assets/materials/floor_temple.png",
	"haunted_forest": "res://assets/materials/floor_forest.png",
	"underground_dungeon": "res://assets/materials/floor_dungeon.png",
	"demonic_castle": "res://assets/materials/floor_castle.png",
	"final_arena": "res://assets/materials/floor_castle.png",
	"training_arena": "res://assets/materials/floor_temple.png",
	"boss_rush": "res://assets/materials/floor_city.png",
}

@onready var nav_region: NavigationRegion3D = $NavigationRegion3D
@onready var env_root: Node3D = $NavigationRegion3D/EnvironmentRoot
@onready var actors_root: Node3D = $ActorsRoot
@onready var world_env: WorldEnvironment = $WorldEnvironment
@onready var dir_light: DirectionalLight3D = $DirectionalLight3D


func _ready() -> void:
	GameEvents.area_change_requested.connect(_on_area_change)
	GameEvents.boss_defeated.connect(_on_boss_defeated)
	_build_area(GameState.current_area_id)


func _on_area_change(area_id: String, _spawn_tag: String) -> void:
	GameState.current_area_id = area_id
	SaveManager.save_game("autosave")
	get_tree().reload_current_scene()


func _make_floor_mat(area_id: String, tint: Color) -> StandardMaterial3D:
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = tint.lightened(0.65)
	fmat.roughness = 0.72
	var tpath := String(FLOOR_TEXTURES.get(area_id, "res://assets/materials/floor_city.png"))
	if ResourceLoader.exists(tpath):
		fmat.albedo_texture = load(tpath)
		fmat.uv1_scale = Vector3(14, 14, 1)
	return fmat


func _add_platform(pos: Vector3, size: Vector3, mat: Material, rot_x_deg: float = 0.0) -> void:
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.position = pos
	sb.rotation_degrees.x = rot_x_deg
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	sb.add_child(mi)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	sb.add_child(cs)
	env_root.add_child(sb)


func _build_area(area_id: String) -> void:
	var adef: Dictionary = DataRegistry.areas.get(area_id, DataRegistry.areas["hub"])
	AudioManager.play_bgm(String(adef.get("bgm", "explore")))

	var sky_col: Color = adef.get("sky", Color(0.1, 0.05, 0.14))
	var accent: Color = adef.get("accent", Color(0.95, 0.25, 0.45))
	if world_env and world_env.environment:
		world_env.environment.background_color = sky_col
		world_env.environment.ambient_light_color = sky_col.lightened(0.42)
		world_env.environment.fog_light_color = sky_col
	if dir_light:
		dir_light.light_color = accent.lerp(Color.WHITE, 0.65)
		dir_light.shadow_enabled = SettingsManager.shadow_quality > 0

	var fmat := _make_floor_mat(area_id, adef.get("floor", Color(0.15, 0.12, 0.16)))
	var trim_mat := StandardMaterial3D.new()
	trim_mat.albedo_color = accent.lerp(Color(0.22, 0.20, 0.28), 0.72)
	trim_mat.roughness = 0.65
	if fmat.albedo_texture:
		trim_mat.albedo_texture = fmat.albedo_texture
		trim_mat.uv1_scale = Vector3(5, 5, 1)

	# Distinct architectural layouts per world area
	var player_spawn := Vector3(0, 0.15, 16.0)
	match area_id:
		"hub":
			# Circular Velvet Sanctum Courtyard + Raised Altar Dais
			_add_platform(Vector3(0, -0.5, 0), Vector3(54, 1.0, 54), fmat)
			_add_platform(Vector3(0, 0.25, -14), Vector3(14, 0.5, 10), trim_mat)
			_add_platform(Vector3(0, 0.05, -7.8), Vector3(6, 0.5, 4), trim_mat, -12.0)
			_add_perimeter_walls(27.0)
			player_spawn = Vector3(0, 0.15, 12.0)
		"dark_city":
			# Ashenspire Gothic Boulevard + Side Raised Terraces + Ruined Houses
			_add_platform(Vector3(0, -0.5, 0), Vector3(44, 1.0, 74), fmat)
			_add_platform(Vector3(-15, 0.8, 0), Vector3(12, 1.6, 52), trim_mat)
			_add_platform(Vector3(15, 0.8, 0), Vector3(12, 1.6, 52), trim_mat)
			_add_platform(Vector3(-8.5, 0.4, 8), Vector3(4, 0.6, 6), trim_mat, 0.0)
			_add_perimeter_walls_rect(22.0, 37.0)
			for z_pos in [-22, -6, 10, 24]:
				_place_prop("house_ruined", Vector3(-18, 1.6, z_pos), PI * 0.5, 1.0, true)
				_place_prop("house_ruined", Vector3(18, 1.6, z_pos), -PI * 0.5, 1.0, true)
			player_spawn = Vector3(0, 0.15, 28.0)
		"ancient_temple":
			# Sunless Sanctuary: Two-Tiered Marble Temple with Dual Side Ramps & Central Dais
			_add_platform(Vector3(0, -0.5, 0), Vector3(64, 1.0, 64), fmat)
			_add_platform(Vector3(0, 0.7, -14), Vector3(24, 1.4, 22), trim_mat)
			_add_platform(Vector3(-7, 0.35, -1.5), Vector3(4.5, 0.7, 7), trim_mat, -16.0)
			_add_platform(Vector3(7, 0.35, -1.5), Vector3(4.5, 0.7, 7), trim_mat, -16.0)
			_add_perimeter_walls(32.0)
			player_spawn = Vector3(0, 0.15, 22.0)
		"haunted_forest":
			# Whispering Thornwood: Winding Dense Tree Glade & Earthen Ridge
			_add_platform(Vector3(0, -0.5, 0), Vector3(70, 1.0, 70), fmat)
			_add_platform(Vector3(-10, 0.4, 4), Vector3(10, 0.8, 10), trim_mat)
			_add_platform(Vector3(11, 0.4, -6), Vector3(10, 0.8, 10), trim_mat)
			_add_perimeter_walls(35.0)
			for tpos in [Vector3(-18, 0, -16), Vector3(18, 0, -14), Vector3(-20, 0, 6), Vector3(20, 0, 8), Vector3(-10, 0, -24), Vector3(12, 0, -24), Vector3(-15, 0, 20), Vector3(15, 0, 18)]:
				_place_prop("tree_haunted", tpos, randf() * TAU, 1.25, true)
			player_spawn = Vector3(0, 0.15, 24.0)
		"underground_dungeon":
			# Netherbound Vaults: Twin Halls Connected by Central Gate Corridor
			_add_platform(Vector3(0, -0.5, 18), Vector3(36, 1.0, 28), fmat)
			_add_platform(Vector3(0, -0.5, 0), Vector3(14, 1.0, 14), trim_mat)
			_add_platform(Vector3(0, -0.5, -20), Vector3(42, 1.0, 32), fmat)
			_add_perimeter_walls_rect(21.0, 36.0)
			_place_prop("arch_gothic", Vector3(0, 0, 0), 0.0, 1.2, false)
			player_spawn = Vector3(0, 0.15, 25.0)
		"demonic_castle":
			# Obsidian Citadel: Grand Bridge Crossing into Fortified Inner Courtyard
			_add_platform(Vector3(0, -0.5, 22), Vector3(28, 1.0, 20), fmat)
			_add_platform(Vector3(0, -0.5, 5), Vector3(12, 1.0, 18), trim_mat)
			_add_platform(Vector3(0, -0.5, -18), Vector3(50, 1.0, 32), fmat)
			_add_perimeter_walls_rect(25.0, 34.0)
			_place_prop("arch_gothic", Vector3(0, 0, -2), 0.0, 1.35, false)
			player_spawn = Vector3(0, 0.15, 26.0)
		"final_arena":
			# Throne of Endless Desire: Eclipse Cathedral + Stepped Obsidian Throne
			_add_platform(Vector3(0, -0.5, 0), Vector3(58, 1.0, 58), fmat)
			_add_platform(Vector3(0, 0.35, -22), Vector3(18, 0.7, 10), trim_mat)
			_place_prop("throne_obsidian", Vector3(0, 0.7, -24.5), 0.0, 1.25, true)
			_add_perimeter_walls(29.0)
			player_spawn = Vector3(0, 0.15, 20.0)
		_:
			_add_platform(Vector3(0, -0.5, 0), Vector3(58, 1.0, 58), fmat)
			_add_perimeter_walls(29.0)
			player_spawn = Vector3(0, 0.15, 16.0)

	_populate_props(area_id, accent, player_spawn)
	_bake_navmesh()
	_spawn_player(player_spawn)

	if area_id == "hub":
		_populate_hub()
	elif area_id == "training_arena":
		_populate_training_arena()
	elif area_id == "boss_rush":
		boss_rush_index = 0
		rush_transitioning = false
		_spawn_shrine(Vector3(-8, 0, 8))
		_spawn_boss(BOSS_RUSH_ORDER[0], Vector3(0, 0, -14))
	else:
		_populate_combat_area(area_id)


func _add_perimeter_walls(half: float) -> void:
	_add_perimeter_walls_rect(half, half)


func _add_perimeter_walls_rect(half_x: float, half_z: float) -> void:
	for side in [
		[Vector3(0, 2.5, -half_z), Vector3(half_x * 2.0, 5, 1)],
		[Vector3(0, 2.5, half_z), Vector3(half_x * 2.0, 5, 1)],
		[Vector3(-half_x, 2.5, 0), Vector3(1, 5, half_z * 2.0)],
		[Vector3(half_x, 2.5, 0), Vector3(1, 5, half_z * 2.0)],
	]:
		var wb := StaticBody3D.new()
		wb.collision_layer = 1
		var wc := CollisionShape3D.new()
		var ws := BoxShape3D.new()
		ws.size = side[1]
		wc.shape = ws
		wb.add_child(wc)
		wb.position = side[0]
		env_root.add_child(wb)


func _bake_navmesh() -> void:
	if nav_region == null:
		return
	var nm := NavigationMesh.new()
	nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nm.cell_size = 0.25
	nm.cell_height = 0.25
	nm.agent_radius = 0.5
	nm.agent_height = 2.0
	nm.agent_max_climb = 0.50
	nm.agent_max_slope = 35.0
	nav_region.navigation_mesh = nm
	nav_region.bake_navigation_mesh(false)


func _spawn_player(spawn_pos: Vector3) -> void:
	player = PLAYER_SCENE.instantiate() as PlayerController
	player.position = spawn_pos
	actors_root.add_child(player)


func _place_prop(glb_name: String, pos: Vector3, rot_y: float = 0.0, scale_v: float = 1.0, with_collider: bool = true) -> void:
	var path := "res://assets/environments/%s.glb" % glb_name
	if not ResourceLoader.exists(path):
		return
	var packed := load(path) as PackedScene
	if packed == null:
		return
	var inst := packed.instantiate() as Node3D
	inst.position = pos
	inst.rotation.y = rot_y
	inst.scale = Vector3.ONE * scale_v
	env_root.add_child(inst)
	if with_collider:
		var sb := StaticBody3D.new()
		sb.collision_layer = 1
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = 0.72 * scale_v
		cyl.height = 3.6 * scale_v
		cs.shape = cyl
		cs.position = Vector3(0, 1.8 * scale_v, 0)
		sb.add_child(cs)
		sb.position = pos
		env_root.add_child(sb)


func _populate_props(area_id: String, accent: Color, player_spawn: Vector3) -> void:
	var prop_primary := "pillar_ruined"
	var prop_secondary := "brazier_flame"
	match area_id:
		"dark_city":
			prop_primary = "arch_gothic"
			prop_secondary = "brazier_flame"
		"ancient_temple":
			prop_primary = "pillar_ruined"
			prop_secondary = "obelisk_rune"
		"haunted_forest":
			prop_primary = "tree_haunted"
			prop_secondary = "crystal_void"
		"underground_dungeon":
			prop_primary = "brazier_flame"
			prop_secondary = "obelisk_rune"
		"demonic_castle", "final_arena":
			prop_primary = "obelisk_rune"
			prop_secondary = "crystal_void"

	for i in range(8):
		var ang := (TAU / 8.0) * i
		var pos := Vector3(cos(ang) * 20.0, 0.0, sin(ang) * 20.0)
		var clear_lane: bool = (area_id == "hub") or (absf(pos.x) >= 7.0)
		if clear_lane and pos.distance_to(player_spawn) > 5.0 and area_id != "underground_dungeon" and area_id != "demonic_castle":
			_place_prop(prop_primary, pos, ang + PI * 0.5, 1.05, true)
		var inner_pos := pos * 0.76
		var inner_clear: bool = (area_id == "hub") or (absf(inner_pos.x) >= 6.5)
		if inner_clear and inner_pos.distance_to(player_spawn) > 5.0:
			_place_prop(prop_secondary, inner_pos, ang, 1.0, false)
			if i % 2 == 0 and SettingsManager.effects_quality > 0:
				var pl := OmniLight3D.new()
				pl.light_color = accent
				pl.light_energy = 2.8
				pl.omni_range = 16.0
				pl.position = inner_pos + Vector3(0, 2.3, 0)
				env_root.add_child(pl)


func _populate_hub() -> void:
	_place_prop("arch_gothic", Vector3(0, 0.5, -15), 0.0, 1.3, false)
	_spawn_shrine(Vector3(7.5, 0, 6.5))
	_spawn_interactable("forge", "", Vector3(-7.5, 0, 6.5), "brazier_flame")
	_spawn_portal("dark_city", Vector3(0, 0.5, -14))
	_spawn_portal("training_arena", Vector3(-11, 0, -8))
	_spawn_portal("boss_rush", Vector3(11, 0, -8))

	var spots := [
		["kaelen", Vector3(-5.0, 0, -1.5), 0.7],
		["seraphina", Vector3(5.0, 0, -1.5), -0.7],
		["isolde", Vector3(-8.5, 0, 2.0), 1.1],
		["freya", Vector3(8.5, 0, 2.0), -1.1],
		["lilith", Vector3(0.0, 0, -5.5), 0.0],
	]
	for s in spots:
		var cid: String = s[0]
		var cdef: Dictionary = DataRegistry.characters[cid]
		var packed := load(String(cdef["model_default"])) as PackedScene
		if packed:
			var npc := packed.instantiate() as Node3D
			npc.position = s[1]
			npc.rotation.y = s[2]
			actors_root.add_child(npc)
		_spawn_interactable("npc", cid, s[1], "")


func _populate_training_arena() -> void:
	_spawn_portal("hub", Vector3(0, 0, 22))
	_spawn_shrine(Vector3(-8, 0, 16))
	_spawn_enemy("ash_ghoul", Vector3(-5, 0, -2))
	_spawn_enemy("iron_sentinel", Vector3(5, 0, -2))
	_spawn_enemy("dusk_assassin", Vector3(0, 0, -8))


func _populate_combat_area(area_id: String) -> void:
	_spawn_portal("hub", Vector3(0, 0, 24))
	_spawn_shrine(Vector3(-8, 0, 18))
	_spawn_chest(Vector3(10, 0, 10))
	_spawn_chest(Vector3(-12, 0, -6))

	var waves := {
		"dark_city": ["ash_ghoul", "ash_ghoul", "blood_acolyte", "crimson_templar"],
		"ancient_temple": ["iron_sentinel", "blight_archer", "void_wisp", "abyssal_matron"],
		"haunted_forest": ["shadow_hound", "shadow_hound", "dusk_assassin", "blight_archer"],
		"underground_dungeon": ["crypt_brute", "iron_sentinel", "blood_acolyte", "bone_executioner"],
		"demonic_castle": ["crimson_templar", "abyssal_matron", "dusk_assassin", "obsidian_golem", "crypt_brute"],
		"final_arena": ["crimson_templar", "abyssal_matron"],
	}
	var list: Array = waves.get(area_id, ["ash_ghoul"])
	for i in range(list.size()):
		var ang := -0.8 + i * 0.45
		var pos := Vector3(sin(ang) * 9.0, 0.0, 2.0 - i * 2.2)
		_spawn_enemy(String(list[i]), pos)

	var boss_id := String(DataRegistry.areas[area_id].get("boss", ""))
	if boss_id != "":
		var b_y := 1.4 if area_id == "ancient_temple" else 0.0
		_spawn_boss(boss_id, Vector3(0, b_y, -18))


func _spawn_enemy(eid: String, pos: Vector3) -> void:
	var e := ENEMY_SCENE.instantiate() as EnemyBase
	e.setup_enemy(eid)
	e.position = pos
	actors_root.add_child(e)


func _spawn_boss(bid: String, pos: Vector3) -> void:
	var b := BOSS_SCENE.instantiate() as BossBase
	b.setup_boss(bid)
	b.position = pos
	actors_root.add_child(b)


func _spawn_portal(dest_id: String, pos: Vector3) -> void:
	_place_prop("crystal_void", pos, 0.0, 1.0, false)
	_spawn_interactable("portal", dest_id, pos, "")


func _spawn_shrine(pos: Vector3) -> void:
	_place_prop("shrine_healing", pos, 0.0, 1.0, true)
	_spawn_interactable("shrine", "", pos, "")


func _spawn_chest(pos: Vector3) -> void:
	_place_prop("chest_ornate", pos, 0.0, 1.0, true)
	_spawn_interactable("chest", "", pos, "")


func _spawn_interactable(kind: String, target_id: String, pos: Vector3, prop_name: String) -> void:
	if prop_name != "":
		_place_prop(prop_name, pos, 0.0, 1.0, false)
	var area := InteractableObject.new()
	area.kind = kind
	area.target_id = target_id
	area.position = pos
	actors_root.add_child(area)


func _on_boss_defeated(bid: String) -> void:
	if GameState.current_area_id == "boss_rush" and not rush_transitioning:
		rush_transitioning = true
		boss_rush_index += 1
		if boss_rush_index < BOSS_RUSH_ORDER.size():
			if player:
				player.hp = minf(player.max_hp, player.hp + player.max_hp * 0.4)
				player._emit_vitals()
			var tw := create_tween()
			tw.tween_interval(1.8)
			tw.tween_callback(func():
				rush_transitioning = false
				_spawn_boss(BOSS_RUSH_ORDER[boss_rush_index], Vector3(0, 0, -14))
			)
		else:
			GameEvents.victory_triggered.emit()
	elif bid == "boss_azrael" and GameState.current_area_id == "final_arena":
		GameEvents.victory_triggered.emit()
