extends Node3D

const PLAYER_SCENE := preload("res://scenes/player/Player.tscn")
const ENEMY_SCENE := preload("res://scenes/enemies/Enemy.tscn")
const BOSS_SCENE := preload("res://scenes/bosses/Boss.tscn")

var player: PlayerController = null
var boss_rush_index: int = 0
const BOSS_RUSH_ORDER := ["boss_malakor", "boss_vaelora", "boss_morwen", "boss_kaelthar", "boss_azrael"]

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


func _build_area(area_id: String) -> void:
	var adef: Dictionary = DataRegistry.areas.get(area_id, DataRegistry.areas["hub"])
	AudioManager.play_bgm(String(adef.get("bgm", "explore")))

	# Atmosphere & Lighting
	var sky_col: Color = adef.get("sky", Color(0.1, 0.05, 0.14))
	var accent: Color = adef.get("accent", Color(0.95, 0.25, 0.45))
	if world_env and world_env.environment:
		world_env.environment.background_color = sky_col
		world_env.environment.ambient_light_color = sky_col.lightened(0.35)
		world_env.environment.fog_light_color = sky_col
	if dir_light:
		dir_light.light_color = accent.lerp(Color.WHITE, 0.65)
		dir_light.shadow_enabled = SettingsManager.shadow_quality > 0

	# Floor geometry inside NavigationRegion3D
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = 1
	var floor_mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	var arena_size := 64.0 if area_id != "final_arena" else 56.0
	box.size = Vector3(arena_size, 1.0, arena_size)
	floor_mesh.mesh = box
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = adef.get("floor", Color(0.15, 0.12, 0.16))
	fmat.roughness = 0.78
	floor_mesh.material_override = fmat
	floor_body.add_child(floor_mesh)
	var fcol := CollisionShape3D.new()
	var fshape := BoxShape3D.new()
	fshape.size = box.size
	fcol.shape = fshape
	floor_body.add_child(fcol)
	floor_body.position = Vector3(0, -0.5, 0)
	env_root.add_child(floor_body)

	# Perimeter walls
	var half := arena_size * 0.5
	for side in [
		[Vector3(0, 2.5, -half), Vector3(arena_size, 5, 1)],
		[Vector3(0, 2.5, half), Vector3(arena_size, 5, 1)],
		[Vector3(-half, 2.5, 0), Vector3(1, 5, arena_size)],
		[Vector3(half, 2.5, 0), Vector3(1, 5, arena_size)],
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

	_populate_props(area_id, accent)
	_bake_navmesh()
	_spawn_player()

	if area_id == "hub":
		_populate_hub()
	elif area_id == "training_arena":
		_populate_training_arena()
	elif area_id == "boss_rush":
		boss_rush_index = 0
		_spawn_shrine(Vector3(-8, 0, 8))
		_spawn_boss(BOSS_RUSH_ORDER[0], Vector3(0, 0, -14))
	else:
		_populate_combat_area(area_id)


func _bake_navmesh() -> void:
	if nav_region == null:
		return
	var nm := NavigationMesh.new()
	nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nm.agent_radius = 0.55
	nm.agent_height = 2.0
	nav_region.navigation_mesh = nm
	nav_region.bake_navigation_mesh(false)


func _spawn_player() -> void:
	player = PLAYER_SCENE.instantiate() as PlayerController
	player.position = Vector3(0, 0.1, 14.0)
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
		cyl.radius = 0.65 * scale_v
		cyl.height = 3.5 * scale_v
		cs.shape = cyl
		cs.position = Vector3(0, 1.75 * scale_v, 0)
		sb.add_child(cs)
		sb.position = pos
		env_root.add_child(sb)


func _populate_props(area_id: String, accent: Color) -> void:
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
		var pos := Vector3(cos(ang) * 21.0, 0.0, sin(ang) * 21.0)
		_place_prop(prop_primary, pos, ang + PI * 0.5, 1.1)
		var inner_pos := pos * 0.76
		if inner_pos.distance_to(Vector3(0, 0, 14)) > 4.5:
			_place_prop(prop_secondary, inner_pos, ang, 1.0, false)
			if i % 2 == 0 and SettingsManager.effects_quality > 0:
				var pl := OmniLight3D.new()
				pl.light_color = accent
				pl.light_energy = 2.6
				pl.omni_range = 14.0
				pl.position = inner_pos + Vector3(0, 2.2, 0)
				env_root.add_child(pl)


func _populate_hub() -> void:
	_place_prop("arch_gothic", Vector3(0, 0, -14), 0.0, 1.3, false)
	_spawn_shrine(Vector3(6.5, 0, 6.5))
	_spawn_interactable("forge", "", Vector3(-6.5, 0, 6.5), "brazier_flame")
	_spawn_portal("dark_city", Vector3(0, 0, -14))
	_spawn_portal("training_arena", Vector3(-11, 0, -8))
	_spawn_portal("boss_rush", Vector3(11, 0, -8))

	# Place the 5 adult heroines around the Velvet Sanctum for dialogue & affinity bonding
	var spots := [
		["kaelen", Vector3(-5.0, 0, -1.5), 0.7],
		["seraphina", Vector3(5.0, 0, -1.5), -0.7],
		["isolde", Vector3(-8.5, 0, 2.0), 1.1],
		["freya", Vector3(8.5, 0, 2.0), -1.1],
		["lilith", Vector3(0.0, 0, -6.5), 0.0],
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
	_spawn_shrine(Vector3(-9, 0, 18))
	_spawn_chest(Vector3(11, 0, 10))
	_spawn_chest(Vector3(-13, 0, -6))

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
		var pos := Vector3(sin(ang) * 10.0, 0.0, -2.0 - i * 1.5)
		_spawn_enemy(String(list[i]), pos)

	var boss_id := String(DataRegistry.areas[area_id].get("boss", ""))
	if boss_id != "":
		_spawn_boss(boss_id, Vector3(0, 0, -18))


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
	if GameState.current_area_id == "boss_rush":
		boss_rush_index += 1
		if boss_rush_index < BOSS_RUSH_ORDER.size():
			_spawn_boss(BOSS_RUSH_ORDER[boss_rush_index], Vector3(0, 0, -14))
		else:
			GameEvents.victory_triggered.emit()
	elif bid == "boss_azrael":
		GameEvents.victory_triggered.emit()
