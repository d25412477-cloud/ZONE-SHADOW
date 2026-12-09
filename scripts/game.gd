extends Node3D

const PLAYER_SPEED := 5.0
const SPRINT_SPEED := 7.2
const LOOK_SENSITIVITY := 0.004
var player: CharacterBody3D
var world_environment: WorldEnvironment
var sky_material: ProceduralSkyMaterial
var sun_light: DirectionalLight3D
var game_time_minutes := 494.0
var world_clock_accumulator := 0.0
var camera: Camera3D
var hud: Label
var hint: Label
var move_touch := -1
var look_touch := -1
var move_origin := Vector2.ZERO
var move_vector := Vector2.ZERO
var look_last := Vector2.ZERO
var yaw := 0.0
var pitch := 0.0
var mobile_jump := false
var pda_panel: PanelContainer
var inventory_panel: PanelContainer
var pause_panel: PanelContainer
var menu_panel: PanelContainer
var settings_panel: PanelContainer
var continue_menu_button: Button
var hud_layer: CanvasLayer
var artifact_nodes: Array[Node3D] = []
var bolt_caches: Array[Node3D] = []
var flashlight: SpotLight3D
var detector_enabled := false
var artifact_count := 0
var inventory_text: Label
var inventory_grid: GridContainer
var equipment_label: Label
var extraction_node: Node3D
var mission_complete := false
var quest_label: Label
var status_label: Label
var detector_label: Label
var weather_label: Label
var objective_label: Label
var ambient_player: AudioStreamPlayer
var footstep_player: AudioStreamPlayer
var footstep_timer := 0.0
var rain_particles: GPUParticles3D
var weather_mode := 0
var health := 100.0
var stamina := 100.0
var hunger := 100.0
var thirst := 100.0
var medkits := 1
var bolts := 10
var food_rations := 2
var water_bottles := 2
var supply_nodes: Array[Node3D] = []
var ammo_nodes: Array[Node3D] = []
var target_nodes: Array[Node3D] = []
var ammo_in_magazine := 12
var reserve_ammo := 48
var weapon_cooldown := 0.0
var weapon_aiming := false
var weapon_label: Label
var weapon_root: Node3D
var targets_hit := 0
var trader_node: Node3D
var guard_node: Node3D
var guard_panel: PanelContainer
var guard_text: Label
var guard_quest_active := false
var guard_quest_complete := false
var scout_node: Node3D
var scout_quest_active := false
var scout_quest_complete := false
var dialogue_scout := false
var trader_panel: PanelContainer
var trader_text: Label
var sprint_enabled := false
var hazard_tick := 0.0
const SAVE_PATH := "user://zone_survival_save.cfg"

func _ready() -> void:
	$StartupFallback.visible = true
	await get_tree().process_frame
	await get_tree().process_frame
	print("ZONE BOOT: starting world generation")
	_build_world()
	_build_player()
	if camera != null:
		camera.make_current()
	_build_hud()
	_show_main_menu()
	if camera == null or not camera.is_inside_tree() or not camera.is_current():
		push_error("ZONE BOOT: active camera was not initialized")
		return
	$StartupFallback.visible = false
	print("ZONE BOOT OK: world, camera and HUD initialized")

func _build_world() -> void:
	world_environment = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	sky_material = ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.10, 0.16, 0.18)
	sky_material.sky_horizon_color = Color(0.48, 0.49, 0.43)
	sky_material.ground_bottom_color = Color(0.12, 0.13, 0.11)
	sky_material.ground_horizon_color = Color(0.40, 0.40, 0.34)
	env.sky.sky_material = sky_material
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.48, 0.49, 0.43)
	env.ambient_light_energy = 0.65
	env.fog_enabled = true
	env.fog_light_color = Color(0.55, 0.57, 0.51)
	env.fog_density = 0.009
	world_environment.environment = env
	add_child(world_environment)

	sun_light = DirectionalLight3D.new()
	sun_light.rotation_degrees = Vector3(-48, -32, 0)
	sun_light.light_color = Color(0.78, 0.75, 0.62)
	sun_light.light_energy = 0.65
	add_child(sun_light)
	_update_world_lighting()

	_make_box("Ground", Vector3(0, -0.55, 0), Vector3(180, 1, 180), Color(0.20, 0.22, 0.17))
	_make_box("Road", Vector3(0, -0.02, 0), Vector3(8, 0.08, 150), Color(0.25, 0.25, 0.21))
	_make_box("RoadMark", Vector3(0, 0.03, 0), Vector3(0.12, 0.02, 150), Color(0.52, 0.48, 0.35))
	for i in range(22):
		var side := -1.0 if i % 2 == 0 else 1.0
		var z := -65.0 + float(i) * 6.0
		_make_tree(Vector3(side * (12.0 + float(i % 4) * 3.0), 0, z), 1.0 + float(i % 3) * 0.18)
	_make_house(Vector3(-15, 0, -16), Vector3(10, 5, 9))
	_make_house(Vector3(17, 0, -36), Vector3(12, 6, 10))
	_make_house(Vector3(-19, 0, 22), Vector3(9, 4, 8))
	_make_house(Vector3(23, 0, 43), Vector3(11, 5, 9))
	_make_anomaly(Vector3(5, 0.1, -23))
	_make_anomaly(Vector3(-7, 0.1, 34))
	_make_anomaly(Vector3(2, 0.1, 9))
	_build_extraction_point()
	_build_trader()
	_build_guard()
	_build_forest_scout()
	_build_world_details()
	_build_forest_zone()
	_build_bolt_caches()
	_build_supply_caches()
	_build_ammo_caches()
	_build_practice_targets()



func _build_ammo_caches() -> void:
	_make_ammo_cache(Vector3(12, 0.45, -31))
	_make_ammo_cache(Vector3(61, 0.45, 39))

func _make_ammo_cache(pos: Vector3) -> void:
	var cache := Node3D.new()
	cache.name = "AmmoSupply"
	cache.position = pos
	var crate := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.72, 0.62, 0.72)
	crate.mesh = mesh
	crate.material_override = _material(Color(0.28, 0.34, 0.25))
	cache.add_child(crate)
	var stripe := MeshInstance3D.new()
	var stripe_mesh := BoxMesh.new()
	stripe_mesh.size = Vector3(0.76, 0.12, 0.76)
	stripe.mesh = stripe_mesh
	stripe.position.y = 0.16
	stripe.material_override = _material(Color(0.66, 0.52, 0.24))
	cache.add_child(stripe)
	add_child(cache)
	ammo_nodes.append(cache)

func _build_practice_targets() -> void:
	_make_practice_target(Vector3(14, 1.0, -18))
	_make_practice_target(Vector3(-24, 1.0, -42))
	_make_practice_target(Vector3(55, 1.0, 18))

func _make_practice_target(pos: Vector3) -> void:
	var target := StaticBody3D.new()
	target.name = "PracticeTarget"
	target.position = pos
	target.add_to_group("shootable")
	var shape_node := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.0, 1.8, 0.35)
	shape_node.shape = shape
	shape_node.position.y = 0.9
	target.add_child(shape_node)
	var board := MeshInstance3D.new()
	var board_mesh := BoxMesh.new()
	board_mesh.size = Vector3(1.0, 1.8, 0.18)
	board.mesh = board_mesh
	board.position.y = 0.9
	board.material_override = _material(Color(0.48, 0.38, 0.23))
	target.add_child(board)
	var center := MeshInstance3D.new()
	var center_mesh := SphereMesh.new()
	center_mesh.radius = 0.18
	center.mesh = center_mesh
	center.position = Vector3(0, 1.0, -0.12)
	var center_mat := StandardMaterial3D.new()
	center_mat.albedo_color = Color(0.72, 0.34, 0.19)
	center_mat.emission_enabled = true
	center_mat.emission = Color(0.28, 0.06, 0.02)
	center.material_override = center_mat
	target.add_child(center)
	add_child(target)
	target_nodes.append(target)

func _build_weapon_model() -> void:
	weapon_root = Node3D.new()
	weapon_root.name = "FieldToolView"
	weapon_root.position = Vector3(0.28, -0.27, -0.55)
	camera.add_child(weapon_root)
	var body := MeshInstance3D.new()
	var body_mesh := BoxMesh.new()
	body_mesh.size = Vector3(0.16, 0.18, 0.58)
	body.mesh = body_mesh
	body.material_override = _material(Color(0.16, 0.19, 0.16))
	weapon_root.add_child(body)
	var grip := MeshInstance3D.new()
	var grip_mesh := BoxMesh.new()
	grip_mesh.size = Vector3(0.12, 0.22, 0.16)
	grip.mesh = grip_mesh
	grip.position = Vector3(0, -0.16, 0.12)
	grip.material_override = _material(Color(0.22, 0.18, 0.13))
	weapon_root.add_child(grip)
	var sight := MeshInstance3D.new()
	var sight_mesh := BoxMesh.new()
	sight_mesh.size = Vector3(0.06, 0.08, 0.10)
	sight.mesh = sight_mesh
	sight.position = Vector3(0, 0.12, -0.08)
	sight.material_override = _material(Color(0.08, 0.09, 0.08))
	weapon_root.add_child(sight)

func _update_weapon_ui() -> void:
	if weapon_label != null:
		weapon_label.text = "ПОЛЕВОЙ КАРАБИН  |  %02d / %02d" % [ammo_in_magazine, reserve_ammo]
	if inventory_grid != null and inventory_grid.get_child_count() == 6:
		inventory_grid.get_child(5).text = "ПАТРОНЫ: %d / %d" % [ammo_in_magazine, reserve_ammo]

func _fire_weapon() -> void:
	if weapon_cooldown > 0.0:
		return
	if ammo_in_magazine <= 0:
		hint.text = "МАГАЗИН ПУСТ — НАЖМИТЕ ПЕРЕЗАРЯДКА"
		return
	ammo_in_magazine -= 1
	weapon_cooldown = 0.28
	if weapon_root != null:
		weapon_root.position.z = -0.48
		var tween := create_tween()
		tween.tween_property(weapon_root, "position:z", -0.55, 0.09)
	var origin := camera.global_position
	var destination := origin + (-camera.global_transform.basis.z * 55.0)
	var query := PhysicsRayQueryParameters3D.create(origin, destination)
	query.exclude = [player.get_rid()]
	query.collision_mask = 1
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		var collider: Object = hit.get("collider")
		if collider is Node and collider.is_in_group("shootable"):
			collider.visible = false
			targets_hit += 1
			hint.text = "УЧЕБНАЯ МИШЕНЬ ПОРАЖЕНА: %d / %d" % [targets_hit, target_nodes.size()]
		else:
			hint.text = "ВЫСТРЕЛ"
	else:
		hint.text = "ВЫСТРЕЛ"
	_update_weapon_ui()

func _reload_weapon() -> void:
	if ammo_in_magazine >= 12:
		hint.text = "МАГАЗИН УЖЕ ПОЛОН"
		return
	if reserve_ammo <= 0:
		hint.text = "НЕТ ПАТРОНОВ В ЗАПАСЕ"
		return
	var needed := 12 - ammo_in_magazine
	var loaded: int = mini(needed, reserve_ammo)
	ammo_in_magazine += loaded
	reserve_ammo -= loaded
	_update_weapon_ui()
	hint.text = "ПЕРЕЗАРЯДКА ЗАВЕРШЕНА"

func _toggle_weapon_aim() -> void:
	weapon_aiming = not weapon_aiming
	camera.fov = 58.0 if weapon_aiming else 78.0
	if weapon_root != null:
		weapon_root.position = Vector3(0.0, -0.22, -0.62) if weapon_aiming else Vector3(0.28, -0.27, -0.55)
	hint.text = "ПРИЦЕЛИВАНИЕ" if weapon_aiming else "ОБЫЧНЫЙ ОБЗОР"


func _build_supply_caches() -> void:
	_make_supply_cache(Vector3(-22, 0.45, -13), "ПАЙОК", Color(0.48, 0.37, 0.19))
	_make_supply_cache(Vector3(22, 0.45, 39), "ВОДА", Color(0.20, 0.40, 0.48))
	_make_supply_cache(Vector3(54, 0.45, -22), "ПАЙОК", Color(0.48, 0.37, 0.19))
	_make_supply_cache(Vector3(62, 0.45, 8), "ВОДА", Color(0.20, 0.40, 0.48))

func _make_supply_cache(pos: Vector3, item_type: String, tint: Color) -> void:
	var cache := Node3D.new()
	cache.name = "Supply_" + item_type
	cache.position = pos
	cache.set_meta("item_type", item_type)
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.62, 0.72, 0.62)
	mesh_instance.mesh = mesh
	mesh_instance.material_override = _material(tint)
	cache.add_child(mesh_instance)
	var marker := MeshInstance3D.new()
	var marker_mesh := BoxMesh.new()
	marker_mesh.size = Vector3(0.68, 0.10, 0.68)
	marker.mesh = marker_mesh
	marker.position.y = 0.18
	marker.material_override = _material(Color(0.72, 0.66, 0.43))
	cache.add_child(marker)
	add_child(cache)
	supply_nodes.append(cache)


func _build_forest_zone() -> void:
	# Дополнительная лесная зона к востоку от главной дороги.
	_make_box("ForestTrail", Vector3(43, -0.01, 0), Vector3(3.2, 0.06, 112), Color(0.19, 0.20, 0.16))
	for i in range(30):
		var row := float(i / 2)
		var side := -1.0 if i % 2 == 0 else 1.0
		var x := 43.0 + side * (5.0 + float((i * 7) % 5) * 2.0)
		var z := -52.0 + row * 7.0
		_make_tree(Vector3(x, 0, z), 0.85 + float(i % 4) * 0.12)
	# Небольшой заброшенный пост у лесной тропы.
	_make_box("ForestOutpostFloor", Vector3(57, 0.12, -18), Vector3(9, 0.24, 8), Color(0.25, 0.25, 0.21))
	_make_box("ForestOutpostWallA", Vector3(57, 1.6, -22), Vector3(9, 3, 0.25), Color(0.29, 0.28, 0.23))
	_make_box("ForestOutpostWallB", Vector3(61.4, 1.6, -18), Vector3(0.25, 3, 8), Color(0.29, 0.28, 0.23))
	_make_box("ForestOutpostWallC", Vector3(52.6, 1.6, -18), Vector3(0.25, 3, 8), Color(0.29, 0.28, 0.23))
	_make_box("ForestOutpostRoof", Vector3(57, 3.15, -18), Vector3(9, 0.25, 8), Color(0.18, 0.20, 0.17))
	_make_box("ForestOutpostCrate", Vector3(56, 0.65, -17), Vector3(1.1, 1.1, 1.1), Color(0.36, 0.27, 0.15))
	# Остов старого автобуса у лесной дороги.
	_make_box("ForestBusBody", Vector3(34, 1.0, 20), Vector3(7.5, 2.0, 2.6), Color(0.25, 0.29, 0.25))
	_make_box("ForestBusRoof", Vector3(34, 2.08, 20), Vector3(7.2, 0.18, 2.45), Color(0.18, 0.22, 0.19))
	for window_x in [31.2, 33.0, 34.8, 36.2]:
		_make_box("BusWindow", Vector3(window_x, 1.55, 18.68), Vector3(1.25, 0.65, 0.08), Color(0.08, 0.13, 0.14))
	# Небольшая наблюдательная вышка как ориентир.
	_make_box("WatchTowerLegA", Vector3(65, 2.2, 28), Vector3(0.22, 4.4, 0.22), Color(0.24, 0.22, 0.17))
	_make_box("WatchTowerLegB", Vector3(68, 2.2, 28), Vector3(0.22, 4.4, 0.22), Color(0.24, 0.22, 0.17))
	_make_box("WatchTowerLegC", Vector3(65, 2.2, 31), Vector3(0.22, 4.4, 0.22), Color(0.24, 0.22, 0.17))
	_make_box("WatchTowerLegD", Vector3(68, 2.2, 31), Vector3(0.22, 4.4, 0.22), Color(0.24, 0.22, 0.17))
	_make_box("WatchTowerDeck", Vector3(66.5, 4.35, 29.5), Vector3(4.0, 0.25, 4.0), Color(0.32, 0.27, 0.18))
	_make_box("WatchTowerRoof", Vector3(66.5, 6.2, 29.5), Vector3(4.4, 0.18, 4.4), Color(0.19, 0.22, 0.18))
	# Камни вдоль тропы как ориентиры.
	for rock_pos in [Vector3(35, 0.45, -34), Vector3(54, 0.55, 8), Vector3(36, 0.4, 39), Vector3(63, 0.5, 48)]:
		var rock := MeshInstance3D.new()
		var rock_mesh := SphereMesh.new()
		rock_mesh.radius = 0.8
		rock_mesh.height = 1.0
		rock.mesh = rock_mesh
		rock.position = rock_pos
		rock.scale = Vector3(1.4, 0.75, 1.1)
		rock.material_override = _material(Color(0.27, 0.29, 0.26))
		add_child(rock)

func _build_world_details() -> void:
	_make_box("AbandonedTruckBody", Vector3(-8, 0.8, -48), Vector3(4.8, 1.5, 2.2), Color(0.24, 0.27, 0.22))
	_make_box("TruckCabin", Vector3(-9.3, 1.65, -48), Vector3(1.9, 1.1, 2.0), Color(0.18, 0.22, 0.20))
	for wheel_x in [-9.5, -6.5]:
		for wheel_z in [-49.0, -47.0]:
			var wheel := MeshInstance3D.new()
			var wheel_mesh := CylinderMesh.new()
			wheel_mesh.top_radius = 0.48
			wheel_mesh.bottom_radius = 0.48
			wheel_mesh.height = 0.28
			wheel.mesh = wheel_mesh
			wheel.position = Vector3(wheel_x, 0.48, wheel_z)
			wheel.rotation_degrees.z = 90
			wheel.material_override = _material(Color(0.07, 0.07, 0.06))
			add_child(wheel)
	_make_box("CampTable", Vector3(6, 0.8, 8), Vector3(2.8, 0.15, 1.4), Color(0.28, 0.20, 0.12))
	_make_box("CampCrateA", Vector3(7.6, 0.45, 7.5), Vector3(0.9, 0.9, 0.9), Color(0.34, 0.27, 0.16))
	_make_box("CampCrateB", Vector3(4.5, 0.45, 8.5), Vector3(0.8, 0.9, 0.8), Color(0.29, 0.25, 0.17))
	_make_box("RadioTowerBase", Vector3(28, 2.5, -12), Vector3(0.35, 5, 0.35), Color(0.25, 0.27, 0.24))
	_make_box("RadioTowerCross", Vector3(28, 4.2, -12), Vector3(3.2, 0.18, 0.18), Color(0.25, 0.27, 0.24))

func _build_bolt_caches() -> void:
	_make_bolt_cache(Vector3(-13, 0.6, -18))
	_make_bolt_cache(Vector3(19, 0.6, -34))
	_make_bolt_cache(Vector3(-18, 0.6, 24))

func _make_bolt_cache(pos: Vector3) -> void:
	var cache := Node3D.new()
	cache.position = pos
	var crate := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.8, 0.7, 0.8)
	crate.mesh = mesh
	crate.material_override = _material(Color(0.42, 0.30, 0.15))
	cache.add_child(crate)
	var stripe := MeshInstance3D.new()
	var stripe_mesh := BoxMesh.new()
	stripe_mesh.size = Vector3(0.84, 0.12, 0.84)
	stripe.mesh = stripe_mesh
	stripe.position.y = 0.18
	stripe.material_override = _material(Color(0.65, 0.52, 0.24))
	cache.add_child(stripe)
	add_child(cache)
	bolt_caches.append(cache)

func _build_trader() -> void:
	trader_node = Node3D.new()
	trader_node.name = "Trader"
	trader_node.position = Vector3(4, 0, 4)
	var body := MeshInstance3D.new()
	var torso := CapsuleMesh.new()
	torso.radius = 0.48
	torso.height = 1.45
	body.mesh = torso
	body.position.y = 1.05
	body.material_override = _material(Color(0.20, 0.25, 0.19))
	trader_node.add_child(body)
	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.3
	head.mesh = head_mesh
	head.position.y = 2.0
	head.material_override = _material(Color(0.55, 0.43, 0.32))
	trader_node.add_child(head)
	var pack := MeshInstance3D.new()
	var pack_mesh := BoxMesh.new()
	pack_mesh.size = Vector3(0.65, 0.8, 0.28)
	pack.mesh = pack_mesh
	pack.position = Vector3(0, 1.1, -0.42)
	pack.material_override = _material(Color(0.32, 0.25, 0.13))
	trader_node.add_child(pack)
	add_child(trader_node)


func _build_guard() -> void:
	guard_node = Node3D.new()
	guard_node.name = "CampGuard"
	guard_node.position = Vector3(-3.5, 0, 5.5)
	var body := MeshInstance3D.new()
	var torso := CapsuleMesh.new()
	torso.radius = 0.42
	torso.height = 1.35
	body.mesh = torso
	body.position.y = 1.0
	body.material_override = _material(Color(0.22, 0.28, 0.24))
	guard_node.add_child(body)
	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.28
	head.mesh = head_mesh
	head.position.y = 1.9
	head.material_override = _material(Color(0.48, 0.39, 0.30))
	guard_node.add_child(head)
	var helmet := MeshInstance3D.new()
	var helmet_mesh := SphereMesh.new()
	helmet_mesh.radius = 0.31
	helmet_mesh.height = 0.22
	helmet.mesh = helmet_mesh
	helmet.position.y = 2.12
	helmet.material_override = _material(Color(0.16, 0.20, 0.17))
	guard_node.add_child(helmet)
	add_child(guard_node)

func _build_forest_scout() -> void:
	scout_node = Node3D.new()
	scout_node.name = "ForestScout"
	scout_node.position = Vector3(57, 0, -14)
	var body := MeshInstance3D.new()
	var torso := CapsuleMesh.new()
	torso.radius = 0.4
	torso.height = 1.35
	body.mesh = torso
	body.position.y = 1.0
	body.material_override = _material(Color(0.30, 0.24, 0.16))
	scout_node.add_child(body)
	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.27
	head.mesh = head_mesh
	head.position.y = 1.9
	head.material_override = _material(Color(0.48, 0.38, 0.29))
	scout_node.add_child(head)
	var hood := MeshInstance3D.new()
	var hood_mesh := SphereMesh.new()
	hood_mesh.radius = 0.32
	hood_mesh.height = 0.42
	hood.mesh = hood_mesh
	hood.position.y = 2.04
	hood.material_override = _material(Color(0.12, 0.15, 0.13))
	scout_node.add_child(hood)
	var backpack := MeshInstance3D.new()
	var pack_mesh := BoxMesh.new()
	pack_mesh.size = Vector3(0.58, 0.72, 0.3)
	backpack.mesh = pack_mesh
	backpack.position = Vector3(0, 1.05, 0.38)
	backpack.material_override = _material(Color(0.20, 0.18, 0.12))
	scout_node.add_child(backpack)
	add_child(scout_node)

func _build_extraction_point() -> void:
	extraction_node = Node3D.new()
	extraction_node.name = "ExtractionPoint"
	extraction_node.position = Vector3(0, 0, -72)
	var base := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 1.0
	cylinder.bottom_radius = 1.4
	cylinder.height = 0.25
	base.mesh = cylinder
	base.position.y = 0.15
	base.material_override = _material(Color(0.28, 0.30, 0.23))
	extraction_node.add_child(base)
	var beacon := MeshInstance3D.new()
	var beam := CylinderMesh.new()
	beam.top_radius = 0.12
	beam.bottom_radius = 0.12
	beam.height = 5.0
	beacon.mesh = beam
	beacon.position.y = 2.7
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(0.25, 0.72, 0.92)
	glow.emission_enabled = true
	glow.emission = Color(0.12, 0.48, 0.9)
	beacon.material_override = glow
	extraction_node.add_child(beacon)
	extraction_node.visible = false
	add_child(extraction_node)

func _material(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 1.0
	return mat

func _make_box(label: String, pos: Vector3, size: Vector3, color: Color) -> void:
	var body := StaticBody3D.new()
	body.name = label
	body.position = pos
	var mesh := MeshInstance3D.new()
	var shape_mesh := BoxMesh.new()
	shape_mesh.size = size
	mesh.mesh = shape_mesh
	mesh.material_override = _material(color)
	body.add_child(mesh)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	add_child(body)

func _make_tree(pos: Vector3, scale_factor: float) -> void:
	var trunk := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.16 * scale_factor
	cylinder.bottom_radius = 0.28 * scale_factor
	cylinder.height = 3.0 * scale_factor
	trunk.mesh = cylinder
	trunk.position = pos + Vector3(0, 1.5 * scale_factor, 0)
	trunk.material_override = _material(Color(0.22, 0.18, 0.13))
	add_child(trunk)
	var crown := MeshInstance3D.new()
	var cone := SphereMesh.new()
	cone.radius = 1.55 * scale_factor
	cone.height = 3.8 * scale_factor
	crown.mesh = cone
	crown.position = pos + Vector3(0, 3.7 * scale_factor, 0)
	crown.material_override = _material(Color(0.16, 0.22, 0.17))
	add_child(crown)

func _make_house(pos: Vector3, size: Vector3) -> void:
	_make_box("AbandonedBuilding", pos + Vector3(0, size.y * 0.5, 0), size, Color(0.31, 0.30, 0.25))
	_make_box("DarkDoorway", pos + Vector3(0, 1.1, size.z * 0.5 + 0.06), Vector3(1.3, 2.2, 0.12), Color(0.09, 0.10, 0.09))
	for x in [-size.x * 0.28, size.x * 0.28]:
		_make_box("BrokenWindow", pos + Vector3(x, size.y * 0.65, size.z * 0.5 + 0.07), Vector3(1.5, 1.2, 0.12), Color(0.10, 0.15, 0.15))

func _make_anomaly(pos: Vector3) -> void:
	var orb := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.65
	sphere.height = 1.3
	orb.mesh = sphere
	orb.position = pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.30, 0.75, 0.65, 0.45)
	mat.emission_enabled = true
	mat.emission = Color(0.12, 0.55, 0.44)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	orb.material_override = mat
	add_child(orb)
	artifact_nodes.append(orb)

func _build_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Player"
	player.position = Vector3(0, 1.2, 12)
	var capsule := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.38
	shape.height = 1.8
	capsule.shape = shape
	player.add_child(capsule)
	camera = Camera3D.new()
	camera.position = Vector3(0, 0.58, 0)
	camera.fov = 78
	camera.current = true
	player.add_child(camera)
	flashlight = SpotLight3D.new()
	flashlight.name = "Flashlight"
	flashlight.light_color = Color(0.86, 0.91, 0.82)
	flashlight.light_energy = 2.2
	flashlight.spot_range = 24.0
	flashlight.spot_angle = 34.0
	flashlight.position = Vector3(0.12, -0.12, -0.18)
	camera.add_child(flashlight)
	add_child(player)
	_build_weather_effects()
	_build_audio_system()
	_build_weapon_model()

func _make_generated_wav(duration: float, looping: bool, footstep: bool) -> AudioStreamWAV:
	var sample_rate := 11025
	var sample_count := int(duration * float(sample_rate))
	var samples := PackedByteArray()
	samples.resize(sample_count)
	for i in range(sample_count):
		var t := float(i) / float(sample_rate)
		var sample := 0.0
		if footstep:
			var envelope := exp(-t * 25.0)
			sample = (sin(TAU * (72.0 - 28.0 * t) * t) * 0.65 + sin(TAU * 145.0 * t) * 0.18) * envelope
		else:
			var noise := sin(float(i) * 12.9898) * 0.45 + sin(float(i) * 0.071) * 0.25 + sin(float(i) * 0.017) * 0.30
			var gust := 0.65 + 0.35 * sin(TAU * 0.22 * t)
			sample = noise * gust * 0.16
		samples[i] = clampi(int(128.0 + sample * 105.0), 0, 255)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_8_BITS
	stream.mix_rate = sample_rate
	stream.stereo = false
	stream.data = samples
	if looping:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = sample_count
	return stream

func _build_audio_system() -> void:
	ambient_player = AudioStreamPlayer.new()
	ambient_player.name = "ZoneWindAmbience"
	ambient_player.stream = _make_generated_wav(4.0, true, false)
	ambient_player.volume_db = -25.0
	add_child(ambient_player)
	ambient_player.play()
	footstep_player = AudioStreamPlayer.new()
	footstep_player.name = "PlayerFootsteps"
	footstep_player.stream = _make_generated_wav(0.16, false, true)
	footstep_player.volume_db = -13.0
	player.add_child(footstep_player)

func _build_weather_effects() -> void:
	rain_particles = GPUParticles3D.new()
	rain_particles.name = "RainParticles"
	rain_particles.amount = 90
	rain_particles.lifetime = 1.5
	rain_particles.emitting = false
	rain_particles.local_coords = true
	rain_particles.position = Vector3(0, 6, 0)
	rain_particles.visibility_aabb = AABB(Vector3(-14, -10, -14), Vector3(28, 22, 28))
	var particle_material := ParticleProcessMaterial.new()
	particle_material.direction = Vector3(0, -1, 0)
	particle_material.spread = 5.0
	particle_material.initial_velocity_min = 12.0
	particle_material.initial_velocity_max = 16.0
	particle_material.gravity = Vector3(0, -9.8, 0)
	particle_material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	particle_material.emission_box_extents = Vector3(12, 4, 12)
	rain_particles.process_material = particle_material
	var drop_mesh := QuadMesh.new()
	drop_mesh.size = Vector2(0.025, 0.32)
	var drop_material := StandardMaterial3D.new()
	drop_material.albedo_color = Color(0.58, 0.68, 0.72, 0.52)
	drop_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	drop_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	drop_mesh.material = drop_material
	rain_particles.draw_pass_1 = drop_mesh
	camera.add_child(rain_particles)

func _cycle_weather() -> void:
	weather_mode = (weather_mode + 1) % 3
	var env := world_environment.environment
	match weather_mode:
		0:
			env.fog_density = 0.009
			rain_particles.emitting = false
			weather_label.text = "ПОГОДА: ЯСНО"
			weather_label.add_theme_color_override("font_color", Color(0.72, 0.79, 0.75))
			hint.text = "ПОГОДА: ЯСНО"
		1:
			env.fog_density = 0.022
			rain_particles.emitting = false
			weather_label.text = "ПОГОДА: ГУСТОЙ ТУМАН"
			weather_label.add_theme_color_override("font_color", Color(0.72, 0.78, 0.82))
			hint.text = "В ЗОНУ ОПУСТИЛСЯ ТУМАН"
		2:
			env.fog_density = 0.014
			rain_particles.emitting = true
			weather_label.text = "ПОГОДА: ДОЖДЬ"
			weather_label.add_theme_color_override("font_color", Color(0.55, 0.72, 0.86))
			hint.text = "НАЧАЛСЯ ДОЖДЬ"

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.name = "HUD"
	hud_layer = layer
	add_child(layer)

	hud = Label.new()
	hud.position = Vector2(22, 16)
	hud.add_theme_font_size_override("font_size", 20)
	hud.add_theme_color_override("font_color", Color(0.88, 0.88, 0.75))
	hud.text = "ZONE: SURVIVAL   |   ДЕНЬ 1   08:14"
	layer.add_child(hud)

	hint = Label.new()
	hint.anchor_left = 0.5
	hint.anchor_top = 1.0
	hint.anchor_right = 0.5
	hint.anchor_bottom = 1.0
	hint.offset_left = -250
	hint.offset_top = -42
	hint.offset_right = 250
	hint.offset_bottom = -12
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 15)
	hint.add_theme_color_override("font_color", Color(0.88, 0.82, 0.63))
	hint.text = "ЗАДАНИЕ: найдите 3 артефакта"
	layer.add_child(hint)

	quest_label = Label.new()
	quest_label.anchor_left = 1.0
	quest_label.anchor_right = 1.0
	quest_label.offset_left = -245
	quest_label.offset_right = -18
	quest_label.offset_top = 18
	quest_label.offset_bottom = 82
	quest_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	quest_label.add_theme_font_size_override("font_size", 16)
	quest_label.add_theme_color_override("font_color", Color(0.86, 0.88, 0.75))
	layer.add_child(quest_label)

	status_label = Label.new()
	status_label.position = Vector2(22, 43)
	status_label.add_theme_font_size_override("font_size", 15)
	status_label.add_theme_color_override("font_color", Color(0.82, 0.88, 0.78))
	layer.add_child(status_label)

	detector_label = Label.new()
	detector_label.position = Vector2(22, 65)
	detector_label.add_theme_font_size_override("font_size", 15)
	detector_label.add_theme_color_override("font_color", Color(0.55, 0.85, 0.72))
	detector_label.text = "ДЕТЕКТОР: ВЫКЛЮЧЕН"
	layer.add_child(detector_label)
	_update_status_ui()
	_update_detector_ui()
	_update_quest_ui()
	weapon_label = Label.new()
	weapon_label.anchor_left = 1.0
	weapon_label.anchor_right = 1.0
	weapon_label.anchor_top = 1.0
	weapon_label.anchor_bottom = 1.0
	weapon_label.offset_left = -250
	weapon_label.offset_right = -22
	weapon_label.offset_top = -62
	weapon_label.offset_bottom = -30
	weapon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	weapon_label.add_theme_font_size_override("font_size", 18)
	weapon_label.add_theme_color_override("font_color", Color(0.91, 0.83, 0.61))
	layer.add_child(weapon_label)
	_update_weapon_ui()

	weather_label = Label.new()
	weather_label.position = Vector2(22, 87)
	weather_label.add_theme_font_size_override("font_size", 15)
	weather_label.add_theme_color_override("font_color", Color(0.72, 0.79, 0.75))
	weather_label.text = "ПОГОДА: ЯСНО"
	layer.add_child(weather_label)

	objective_label = Label.new()
	objective_label.anchor_left = 0.5
	objective_label.anchor_right = 0.5
	objective_label.offset_left = -190
	objective_label.offset_right = 190
	objective_label.offset_top = 18
	objective_label.offset_bottom = 48
	objective_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	objective_label.add_theme_font_size_override("font_size", 17)
	objective_label.add_theme_color_override("font_color", Color(0.92, 0.83, 0.58))
	layer.add_child(objective_label)

	var crosshair := Label.new()
	crosshair.anchor_left = 0.5
	crosshair.anchor_top = 0.5
	crosshair.anchor_right = 0.5
	crosshair.anchor_bottom = 0.5
	crosshair.offset_left = -8
	crosshair.offset_top = -15
	crosshair.offset_right = 8
	crosshair.offset_bottom = 15
	crosshair.text = "+"
	crosshair.add_theme_font_size_override("font_size", 24)
	crosshair.add_theme_color_override("font_color", Color(0.9, 0.92, 0.82, 0.8))
	layer.add_child(crosshair)

	var joystick := Label.new()
	joystick.anchor_left = 0.0
	joystick.anchor_top = 1.0
	joystick.anchor_bottom = 1.0
	joystick.offset_left = 35
	joystick.offset_top = -150
	joystick.offset_bottom = -45
	joystick.text = "◉"
	joystick.add_theme_font_size_override("font_size", 76)
	joystick.add_theme_color_override("font_color", Color(0.78, 0.83, 0.76, 0.45))
	layer.add_child(joystick)

	_make_hud_button(layer, "ПРЫЖОК", 1.0, 1.0, -145, -105, -25, -65, _on_jump_pressed)
	_make_hud_button(layer, "ОБЫСКАТЬ", 1.0, 1.0, -250, -105, -150, -65, _interact)
	_make_hud_button(layer, "ПДА", 1.0, 1.0, -225, -185, -155, -145, _toggle_pda)
	_make_hud_button(layer, "РЮКЗАК", 1.0, 1.0, -145, -185, -25, -145, _toggle_inventory)
	_make_hud_button(layer, "Ⅱ", 1.0, 0.0, -66, 18, -18, 66, _toggle_pause)
	_make_hud_button(layer, "БЕГ", 1.0, 1.0, -250, -255, -150, -215, _toggle_sprint)
	_make_hud_button(layer, "АПТЕЧКА", 1.0, 1.0, -145, -255, -25, -215, _use_medkit)
	_make_hud_button(layer, "ПОГОДА", 0.0, 1.0, 22, -220, 122, -180, _cycle_weather)
	_make_hud_button(layer, "ФОНАРЬ", 1.0, 1.0, -250, -315, -150, -275, _toggle_flashlight)
	_make_hud_button(layer, "ДЕТЕКТОР", 1.0, 1.0, -145, -315, -25, -275, _toggle_detector)
	_make_hud_button(layer, "ОГОНЬ", 1.0, 1.0, -125, -385, -25, -345, _fire_weapon)
	_make_hud_button(layer, "ПЕРЕЗАРЯДКА", 1.0, 1.0, -145, -435, -25, -395, _reload_weapon)
	_make_hud_button(layer, "ПРИЦЕЛ", 1.0, 1.0, -250, -385, -150, -345, _toggle_weapon_aim)

	pda_panel = _make_info_panel(layer, "КПК  /  КАРТА ЗОНЫ", "СВАЛКА\n\nТекущее положение: окраина деревни\n\nЗадание: найти артефакты и изучить аномалии.\nОпасность: неизвестна.")
	inventory_panel = _make_info_panel(layer, "РЮКЗАК", "СНАРЯЖЕНИЕ")
	_build_inventory_controls()
	pause_panel = _make_info_panel(layer, "ПАУЗА", "ИГРА ПРИОСТАНОВЛЕНА\n\nНажмите «ПРОДОЛЖИТЬ», чтобы вернуться в Зону.")
	pda_panel.visible = false
	inventory_panel.visible = false
	pause_panel.visible = false
	settings_panel = _make_info_panel(layer, "НАСТРОЙКИ", "УПРАВЛЕНИЕ: сенсорное\nГРАФИКА: совместимый режим\nКАМЕРА: от первого лица\n\nНастройки графики можно будет расширить позже.")
	settings_panel.visible = false
	trader_panel = _make_info_panel(layer, "ТОРГОВЕЦ", "СТАЛКЕР: Есть что обменять?\\n\\nТорговец: Аптечка стоит 5 болтов.")
	trader_panel.visible = false
	guard_panel = _make_info_panel(layer, "СТАЛКЕР У КОСТРА", "Дежурный: На северной тропе остались припасы. Принеси 10 болтов — поделюсь аптечкой.")
	guard_panel.visible = false
	var guard_column := guard_panel.get_child(0) as VBoxContainer
	guard_text = guard_column.get_child(1) as Label
	var guard_quest_button := Button.new()
	guard_quest_button.text = "ПОГОВОРИТЬ / СДАТЬ ПРИПАСЫ"
	guard_quest_button.pressed.connect(_talk_to_current_npc)
	guard_column.add_child(guard_quest_button)
	var trader_column := trader_panel.get_child(0) as VBoxContainer
	trader_text = trader_column.get_child(1) as Label
	var buy_medkit := Button.new()
	buy_medkit.text = "КУПИТЬ АПТЕЧКУ — 5 БОЛТОВ"
	buy_medkit.pressed.connect(_buy_medkit)
	trader_column.add_child(buy_medkit)
	var settings_column := settings_panel.get_child(0) as VBoxContainer
	var settings_back := Button.new()
	settings_back.text = "НАЗАД В МЕНЮ"
	settings_back.pressed.connect(_show_main_menu)
	settings_column.add_child(settings_back)
	var pause_column := pause_panel.get_child(0) as VBoxContainer
	var save_button := Button.new()
	save_button.text = "СОХРАНИТЬ ИГРУ"
	save_button.pressed.connect(_save_game)
	pause_column.add_child(save_button)
	var menu_button := Button.new()
	menu_button.text = "В ГЛАВНОЕ МЕНЮ"
	menu_button.pressed.connect(_return_to_menu)
	pause_column.add_child(menu_button)
	_build_main_menu(layer)
	_update_inventory()

func _build_main_menu(layer: CanvasLayer) -> void:
	menu_panel = PanelContainer.new()
	menu_panel.anchor_left = 0.5
	menu_panel.anchor_top = 0.5
	menu_panel.anchor_right = 0.5
	menu_panel.anchor_bottom = 0.5
	menu_panel.offset_left = -190
	menu_panel.offset_top = -205
	menu_panel.offset_right = 190
	menu_panel.offset_bottom = 205
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.025, 0.035, 0.03, 0.97)
	style.border_color = Color(0.72, 0.55, 0.22)
	style.set_border_width_all(3)
	style.set_corner_radius_all(7)
	menu_panel.add_theme_stylebox_override("panel", style)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 13)
	menu_panel.add_child(column)
	var title := Label.new()
	title.text = "ZONE: SURVIVAL"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color(0.91, 0.69, 0.25))
	column.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "ТЕРРИТОРИЯ НЕ ЖДЁТ\nANDROID • ARMv7 • v0.1"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 13)
	subtitle.add_theme_color_override("font_color", Color(0.72, 0.76, 0.68))
	column.add_child(subtitle)
	_add_menu_button(column, "НОВАЯ ИГРА", _start_new_game)
	continue_menu_button = _add_menu_button(column, "ПРОДОЛЖИТЬ", _continue_game)
	continue_menu_button.disabled = not FileAccess.file_exists(SAVE_PATH)
	_add_menu_button(column, "НАСТРОЙКИ", _open_settings)
	_add_menu_button(column, "ВЫХОД", _exit_game)
	layer.add_child(menu_panel)

func _add_menu_button(parent: VBoxContainer, caption: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(0, 48)
	button.add_theme_font_size_override("font_size", 17)
	button.add_theme_color_override("font_color", Color(0.93, 0.88, 0.73))
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.10, 0.12, 0.09, 0.95)
	normal.border_color = Color(0.52, 0.43, 0.22)
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(4)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", normal)
	button.add_theme_stylebox_override("pressed", normal)
	button.pressed.connect(callback)
	parent.add_child(button)
	return button

func _show_main_menu() -> void:
	menu_panel.visible = true
	pause_panel.visible = false
	pda_panel.visible = false
	inventory_panel.visible = false
	settings_panel.visible = false
	if trader_panel != null:
		trader_panel.visible = false
	if guard_panel != null:
		guard_panel.visible = false
	move_vector = Vector2.ZERO

func _start_new_game() -> void:
	player.position = Vector3(0, 1.2, 12)
	artifact_count = 0
	game_time_minutes = 494.0
	_update_world_lighting()
	health = 100.0
	stamina = 100.0
	medkits = 1
	bolts = 10
	sprint_enabled = false
	mission_complete = false
	extraction_node.visible = false
	for artifact in artifact_nodes:
		artifact.visible = true
	for cache in bolt_caches:
		cache.visible = true
	_update_inventory()
	_update_weapon_ui()
	_update_quest_ui()
	_update_status_ui()
	player.velocity = Vector3.ZERO
	yaw = 0.0
	pitch = 0.0
	player.rotation = Vector3.ZERO
	camera.rotation = Vector3.ZERO
	menu_panel.visible = false

func _continue_game() -> void:
	var save := ConfigFile.new()
	if save.load(SAVE_PATH) != OK:
		return
	player.position = save.get_value("player", "position", Vector3(0, 1.2, 12))
	for i in range(artifact_nodes.size()):
		artifact_nodes[i].visible = not save.get_value("artifacts", "collected_" + str(i), false)
	for i in range(bolt_caches.size()):
		bolt_caches[i].visible = not save.get_value("caches", "collected_" + str(i), false)
	for i in range(supply_nodes.size()):
		supply_nodes[i].visible = not save.get_value("supplies", "collected_" + str(i), false)
	for i in range(ammo_nodes.size()):
		ammo_nodes[i].visible = not save.get_value("ammo", "collected_" + str(i), false)
	for i in range(target_nodes.size()):
		target_nodes[i].visible = not save.get_value("targets", "destroyed_" + str(i), false)
	yaw = save.get_value("player", "yaw", 0.0)
	pitch = save.get_value("player", "pitch", 0.0)
	artifact_count = save.get_value("player", "artifacts", 0)
	mission_complete = save.get_value("player", "mission_complete", false)
	health = save.get_value("player", "health", 100.0)
	stamina = save.get_value("player", "stamina", 100.0)
	medkits = save.get_value("player", "medkits", 1)
	bolts = save.get_value("player", "bolts", 10)
	food_rations = save.get_value("player", "food_rations", 2)
	water_bottles = save.get_value("player", "water_bottles", 2)
	ammo_in_magazine = save.get_value("player", "ammo_magazine", 12)
	reserve_ammo = save.get_value("player", "reserve_ammo", 48)
	targets_hit = save.get_value("player", "targets_hit", 0)
	guard_quest_active = save.get_value("quests", "guard_active", false)
	guard_quest_complete = save.get_value("quests", "guard_complete", false)
	scout_quest_active = save.get_value("quests", "scout_active", false)
	scout_quest_complete = save.get_value("quests", "scout_complete", false)
	game_time_minutes = save.get_value("world", "time_minutes", 494.0)
	_update_world_lighting()
	extraction_node.visible = artifact_count >= 3 and not mission_complete
	_update_inventory()
	_update_quest_ui()
	_update_status_ui()
	if guard_text != null:
		_update_guard_dialogue()
	player.rotation.y = yaw
	camera.rotation.x = pitch
	player.velocity = Vector3.ZERO
	menu_panel.visible = false

func _save_game() -> void:
	var save := ConfigFile.new()
	save.set_value("player", "position", player.position)
	save.set_value("player", "yaw", yaw)
	save.set_value("player", "pitch", pitch)
	save.set_value("player", "artifacts", artifact_count)
	save.set_value("player", "mission_complete", mission_complete)
	save.set_value("player", "health", health)
	save.set_value("player", "stamina", stamina)
	save.set_value("player", "medkits", medkits)
	save.set_value("player", "bolts", bolts)
	save.set_value("player", "food_rations", food_rations)
	save.set_value("player", "water_bottles", water_bottles)
	save.set_value("player", "ammo_magazine", ammo_in_magazine)
	save.set_value("player", "reserve_ammo", reserve_ammo)
	save.set_value("player", "targets_hit", targets_hit)
	save.set_value("quests", "guard_active", guard_quest_active)
	save.set_value("quests", "guard_complete", guard_quest_complete)
	save.set_value("quests", "scout_active", scout_quest_active)
	save.set_value("quests", "scout_complete", scout_quest_complete)
	save.set_value("world", "time_minutes", game_time_minutes)
	for i in range(artifact_nodes.size()):
		save.set_value("artifacts", "collected_" + str(i), not artifact_nodes[i].visible)
	for i in range(bolt_caches.size()):
		save.set_value("caches", "collected_" + str(i), not bolt_caches[i].visible)
	for i in range(supply_nodes.size()):
		save.set_value("supplies", "collected_" + str(i), not supply_nodes[i].visible)
	for i in range(ammo_nodes.size()):
		save.set_value("ammo", "collected_" + str(i), not ammo_nodes[i].visible)
	for i in range(target_nodes.size()):
		save.set_value("targets", "destroyed_" + str(i), not target_nodes[i].visible)
	if save.save(SAVE_PATH) == OK:
		if continue_menu_button != null:
			continue_menu_button.disabled = false
		hint.text = "ИГРА СОХРАНЕНА"
		pause_panel.visible = false

func _return_to_menu() -> void:
	_save_game()
	_show_main_menu()

func _open_settings() -> void:
	menu_panel.visible = false
	settings_panel.visible = true

func _exit_game() -> void:
	get_tree().quit()

func _make_hud_button(layer: CanvasLayer, caption: String, ax: float, ay: float, left: float, top: float, right: float, bottom: float, callback: Callable) -> void:
	var button := Button.new()
	button.text = caption
	button.anchor_left = ax
	button.anchor_right = ax
	button.anchor_top = ay
	button.anchor_bottom = ay
	button.offset_left = left
	button.offset_top = top
	button.offset_right = right
	button.offset_bottom = bottom
	button.add_theme_font_size_override("font_size", 14)
	button.add_theme_color_override("font_color", Color(0.95, 0.91, 0.77))
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.055, 0.075, 0.07, 0.82)
	style.border_color = Color(0.55, 0.48, 0.27, 0.9)
	style.set_border_width_all(2)
	style.set_corner_radius_all(5)
	button.add_theme_stylebox_override("normal", style)
	button.add_theme_stylebox_override("hover", style)
	button.add_theme_stylebox_override("pressed", style)
	button.pressed.connect(callback)
	layer.add_child(button)

func _make_info_panel(layer: CanvasLayer, heading: String, body: String) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_top = 0.5
	panel.anchor_right = 0.5
	panel.anchor_bottom = 0.5
	if heading == "РЮКЗАК":
		panel.offset_left = -220
		panel.offset_top = -190
		panel.offset_right = 220
		panel.offset_bottom = 190
	else:
		panel.offset_left = -190
		panel.offset_top = -145
		panel.offset_right = 190
		panel.offset_bottom = 145
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.045, 0.04, 0.96)
	style.border_color = Color(0.62, 0.49, 0.22)
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	panel.add_theme_stylebox_override("panel", style)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 16)
	panel.add_child(column)
	var title := Label.new()
	title.text = heading
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color(0.95, 0.69, 0.19))
	column.add_child(title)
	var text_label := Label.new()
	text_label.text = body
	text_label.add_theme_font_size_override("font_size", 17)
	text_label.add_theme_color_override("font_color", Color(0.84, 0.85, 0.77))
	column.add_child(text_label)
	if heading == "РЮКЗАК":
		inventory_text = text_label
	var close := Button.new()
	close.text = "ЗАКРЫТЬ / ПРОДОЛЖИТЬ"
	close.pressed.connect(func(): panel.visible = false)
	column.add_child(close)
	layer.add_child(panel)
	return panel

func _on_jump_pressed() -> void:
	mobile_jump = true

func _toggle_sprint() -> void:
	sprint_enabled = not sprint_enabled
	hint.text = "БЕГ ВКЛЮЧЁН" if sprint_enabled else "ОБЫЧНЫЙ ШАГ"

func _buy_medkit() -> void:
	if bolts < 5:
		trader_text.text = "ТОРГОВЕЦ: Не хватает болтов. Приходи, когда найдёшь."
		return
	bolts -= 5
	medkits += 1
	_update_inventory()
	trader_text.text = "ТОРГОВЕЦ: Сделка состоялась. Береги себя.\\n\\nБолтов: %d\\nАптечек: %d" % [bolts, medkits]

func _update_objective_compass() -> void:
	if objective_label == null or player == null:
		return
	var target_position := Vector3.ZERO
	var target_name := ""
	if mission_complete:
		objective_label.text = "ЦЕЛЬ: МИССИЯ ВЫПОЛНЕНА"
		return
	if artifact_count >= 3:
		target_position = extraction_node.global_position
		target_name = "ЭВАКУАЦИЯ"
	else:
		var nearest_distance := INF
		for artifact in artifact_nodes:
			if is_instance_valid(artifact) and artifact.visible:
				var distance := player.global_position.distance_to(artifact.global_position)
				if distance < nearest_distance:
					nearest_distance = distance
					target_position = artifact.global_position
		if nearest_distance < INF:
			target_name = "АРТЕФАКТ"
	if target_name == "":
		objective_label.text = "ЦЕЛЬ: ИЩИТЕ АРТЕФАКТЫ"
		return
	var offset := target_position - player.global_position
	var distance_to_target := offset.length()
	var local_direction := player.global_transform.basis.inverse() * offset
	var angle := atan2(local_direction.x, -local_direction.z)
	var sector := int(round(angle / (PI / 4.0)))
	var arrows := ["↑", "↗", "→", "↘", "↓", "↙", "←", "↖"]
	var arrow_index := (sector + 8) % 8
	objective_label.text = "%s  %s  %.0f м" % [target_name, arrows[arrow_index], distance_to_target]

func _toggle_detector() -> void:
	detector_enabled = not detector_enabled
	hint.text = "ДЕТЕКТОР ВКЛЮЧЁН" if detector_enabled else "ДЕТЕКТОР ВЫКЛЮЧЕН"
	_update_detector_ui()

func _update_detector_ui() -> void:
	if detector_label == null:
		return
	if not detector_enabled:
		detector_label.text = "ДЕТЕКТОР: ВЫКЛЮЧЕН"
		detector_label.add_theme_color_override("font_color", Color(0.55, 0.62, 0.56))
		return
	var nearest_distance := 999.0
	for anomaly in artifact_nodes:
		if is_instance_valid(anomaly) and anomaly.visible:
			nearest_distance = min(nearest_distance, player.global_position.distance_to(anomaly.global_position))
	if nearest_distance < 999.0:
		if nearest_distance < 4.0:
			detector_label.text = "ДЕТЕКТОР: СИЛЬНЫЙ СИГНАЛ — %.1f м" % nearest_distance
			detector_label.add_theme_color_override("font_color", Color(1.0, 0.38, 0.25))
		elif nearest_distance < 12.0:
			detector_label.text = "ДЕТЕКТОР: СИГНАЛ — %.1f м" % nearest_distance
			detector_label.add_theme_color_override("font_color", Color(0.95, 0.75, 0.32))
		else:
			detector_label.text = "ДЕТЕКТОР: слабый сигнал — %.0f м" % nearest_distance
			detector_label.add_theme_color_override("font_color", Color(0.55, 0.85, 0.72))
	else:
		detector_label.text = "ДЕТЕКТОР: сигналов нет"
		detector_label.add_theme_color_override("font_color", Color(0.55, 0.85, 0.72))

func _toggle_flashlight() -> void:
	flashlight.visible = not flashlight.visible
	hint.text = "ФОНАРЬ ВКЛЮЧЁН" if flashlight.visible else "ФОНАРЬ ВЫКЛЮЧЕН"

func _use_food_ration() -> void:
	if food_rations <= 0:
		hint.text = "СУХПАЙКОВ НЕТ"
		return
	if hunger >= 100.0:
		hint.text = "ГОЛОД НЕ БЕСПОКОИТ"
		return
	food_rations -= 1
	hunger = min(100.0, hunger + 35.0)
	_update_inventory()
	_update_status_ui()
	hint.text = "СУХПАЙОК ИСПОЛЬЗОВАН"

func _drink_water() -> void:
	if water_bottles <= 0:
		hint.text = "ВОДЫ НЕТ"
		return
	if thirst >= 100.0:
		hint.text = "ЖАЖДА НЕ БЕСПОКОИТ"
		return
	water_bottles -= 1
	thirst = min(100.0, thirst + 40.0)
	_update_inventory()
	_update_status_ui()
	hint.text = "ВОДА ВЫПИТА"

func _use_medkit() -> void:
	if medkits <= 0:
		hint.text = "АПТЕЧЕК НЕТ"
		return
	if health >= 100.0:
		hint.text = "ЗДОРОВЬЕ В ПОРЯДКЕ"
		return
	medkits -= 1
	health = min(100.0, health + 40.0)
	_update_inventory()
	_update_status_ui()
	hint.text = "АПТЕЧКА ИСПОЛЬЗОВАНА"

func _interact() -> void:
	if artifact_count >= 3 and not mission_complete and player.global_position.distance_to(extraction_node.global_position) < 4.5:
		mission_complete = true
		extraction_node.visible = false
		_update_quest_ui()
		hint.text = "ЗАДАНИЕ ВЫПОЛНЕНО! Вы добрались до точки эвакуации."
		return
	var nearest_cache: Node3D = null
	var cache_distance := 3.0
	for cache in bolt_caches:
		if cache.visible:
			var d := player.global_position.distance_to(cache.global_position)
			if d < cache_distance:
				nearest_cache = cache
				cache_distance = d
	if nearest_cache != null:
		nearest_cache.visible = false
		bolts += 5
		_update_inventory()
		_update_quest_ui()
		if guard_panel.visible:
			_update_guard_dialogue()
		hint.text = "В ЯЩИКЕ НАЙДЕНО 5 БОЛТОВ"
		return
	var nearest_supply: Node3D = null
	var supply_distance := 3.0
	for supply in supply_nodes:
		if supply.visible:
			var distance_to_supply := player.global_position.distance_to(supply.global_position)
			if distance_to_supply < supply_distance:
				nearest_supply = supply
				supply_distance = distance_to_supply
	if nearest_supply != null:
		nearest_supply.visible = false
		var supply_type := str(nearest_supply.get_meta("item_type", "ПАЙОК"))
		if supply_type == "ВОДА":
			water_bottles += 1
			hint.text = "НАЙДЕНА БУТЫЛКА ВОДЫ"
		else:
			food_rations += 1
			hint.text = "НАЙДЕН СУХПАЙОК"
		_update_inventory()
		return
	var nearest_ammo: Node3D = null
	var ammo_distance := 3.0
	for ammo_cache in ammo_nodes:
		if ammo_cache.visible:
			var ammo_d := player.global_position.distance_to(ammo_cache.global_position)
			if ammo_d < ammo_distance:
				nearest_ammo = ammo_cache
				ammo_distance = ammo_d
	if nearest_ammo != null:
		nearest_ammo.visible = false
		reserve_ammo += 24
		_update_inventory()
		_update_weapon_ui()
		hint.text = "НАЙДЕНЫ ПАТРОНЫ: +24"
		return
	var nearest: Node3D = null
	var nearest_distance := 3.5
	for artifact in artifact_nodes:
		if is_instance_valid(artifact) and artifact.visible:
			var distance := player.global_position.distance_to(artifact.global_position)
			if distance < nearest_distance:
				nearest = artifact
				nearest_distance = distance
	if player.global_position.distance_to(scout_node.global_position) < 3.8:
		guard_panel.visible = true
		trader_panel.visible = false
		pda_panel.visible = false
		inventory_panel.visible = false
		pause_panel.visible = false
		dialogue_scout = true
		_update_scout_dialogue()
		return
	if player.global_position.distance_to(guard_node.global_position) < 3.8:
		guard_panel.visible = true
		trader_panel.visible = false
		pda_panel.visible = false
		inventory_panel.visible = false
		pause_panel.visible = false
		dialogue_scout = false
		_update_guard_dialogue()
		return
	if player.global_position.distance_to(trader_node.global_position) < 3.8:
		trader_panel.visible = true
		pda_panel.visible = false
		inventory_panel.visible = false
		pause_panel.visible = false
		trader_text.text = "ТОРГОВЕЦ: Аптечка — 5 болтов.\\n\\nУ тебя болтов: %d\\nАптечек: %d\\n\\nНе суйся в аномалии без подготовки." % [bolts, medkits]
		return
	if nearest != null:
		nearest.visible = false
		artifact_count += 1
		bolts += 2
		_update_inventory()
		if artifact_count >= 3:
			extraction_node.visible = true
			hint.text = "ВСЕ АРТЕФАКТЫ НАЙДЕНЫ! Идите к синему маяку на севере."
		else:
			hint.text = "НАЙДЕН АРТЕФАКТ! +2 болта. Найдено: %d / 3" % artifact_count
		_update_quest_ui()
	else:
		hint.text = "РЯДОМ НЕТ ПРЕДМЕТОВ ДЛЯ ОБЫСКА"

func _talk_to_current_npc() -> void:
	if dialogue_scout:
		_talk_to_scout()
	else:
		_talk_to_guard()

func _talk_to_guard() -> void:
	if guard_quest_complete:
		guard_text.text = "Дежурный: Спасибо, сталкер. Теперь на посту есть запас. Береги себя."
	elif not guard_quest_active:
		guard_quest_active = true
		guard_text.text = "Дежурный: Договорились. Найди ящики вдоль дороги, собери 10 болтов и возвращайся."
		hint.text = "НОВОЕ ЗАДАНИЕ: принести дежурному 10 болтов"
	else:
		if bolts >= 10:
			bolts -= 10
			medkits += 1
			guard_quest_active = false
			guard_quest_complete = true
			_update_inventory()
			_update_quest_ui()
			guard_text.text = "Дежурный: Отличная работа. Вот аптечка — она тебе пригодится."
			hint.text = "ПОБОЧНОЕ ЗАДАНИЕ ВЫПОЛНЕНО: получена аптечка"
		else:
			guard_text.text = "Дежурный: Нужно ещё %d болтов. Ищи ящики у дороги." % (10 - bolts)

func _talk_to_scout() -> void:
	if scout_quest_complete:
		guard_text.text = "Разведчик: Спасибо за помощь. Теперь у меня есть запас медикаментов. Удачи на тропе."
	elif not scout_quest_active:
		scout_quest_active = true
		guard_text.text = "Разведчик: На старом посту не хватает припасов. Принеси 15 болтов — обменяю их на две аптечки."
		hint.text = "НОВОЕ ЗАДАНИЕ: принести разведчику 15 болтов"
		_update_quest_ui()
	elif bolts >= 15:
		bolts -= 15
		medkits += 2
		scout_quest_active = false
		scout_quest_complete = true
		_update_inventory()
		_update_quest_ui()
		guard_text.text = "Разведчик: Отлично сработано. Забирай две аптечки и будь осторожен."
		hint.text = "ЗАДАНИЕ РАЗВЕДЧИКА ВЫПОЛНЕНО: получено 2 аптечки"
	else:
		guard_text.text = "Разведчик: Нужно ещё %d болтов. Ищи ящики вдоль лесной тропы." % (15 - bolts)

func _update_scout_dialogue() -> void:
	if scout_quest_complete:
		guard_text.text = "Разведчик: Спасибо за помощь, сталкер. Береги себя."
	elif scout_quest_active:
		guard_text.text = "Разведчик: Принеси 15 болтов. Сейчас у тебя: %d." % bolts
	else:
		guard_text.text = "Разведчик: В лесном посту нужны припасы. Принеси 15 болтов — отдам две аптечки."

func _update_guard_dialogue() -> void:
	if guard_quest_complete:
		guard_text.text = "Дежурный: Спасибо за помощь. Удачи в Зоне."
	elif guard_quest_active:
		guard_text.text = "Дежурный: Принеси 10 болтов. Сейчас у тебя: %d." % bolts
	else:
		guard_text.text = "Дежурный: На северной тропе остались припасы. Принеси 10 болтов — поделюсь аптечкой."

func _update_quest_ui() -> void:
	if quest_label == null:
		return
	if mission_complete:
		quest_label.text = "МИССИЯ ЗАВЕРШЕНА"
	elif artifact_count >= 3:
		quest_label.text = "ЦЕЛЬ: добраться до маяка"
	else:
		quest_label.text = "ЦЕЛЬ: найти артефакты\nНАЙДЕНО: %d / 3" % artifact_count
	if guard_quest_complete:
		quest_label.text += "\nПОБОЧНОЕ: выполнено"
	elif guard_quest_active:
		quest_label.text += "\nПОБОЧНОЕ: болты %d / 10" % min(bolts, 10)
	if scout_quest_complete:
		quest_label.text += "\nРАЗВЕДЧИК: выполнено"
	elif scout_quest_active:
		quest_label.text += "\nРАЗВЕДЧИК: болты %d / 15" % min(bolts, 15)
	if pda_panel != null:
		var pda_text := pda_panel.get_child(0).get_child(1) as Label
		if mission_complete:
			pda_text.text = "СВАЛКА\n\nМиссия выполнена. Вы добрались до точки эвакуации.\n\nСтатус: успешно."
		elif artifact_count >= 3:
			pda_text.text = "СВАЛКА\n\nВсе 3 артефакта найдены.\n\nСледующая цель: добраться до синего маяка на севере."
		else:
			pda_text.text = "СВАЛКА\n\nНайдено артефактов: %d / 3\n\nЗадание: исследовать деревню и найти артефакты." % artifact_count

func _build_inventory_controls() -> void:
	var column := inventory_panel.get_child(0) as VBoxContainer
	inventory_text = column.get_child(1) as Label
	inventory_text.text = "СНАРЯЖЕНИЕ И ПРИПАСЫ"
	equipment_label = Label.new()
	equipment_label.text = "ЭКИПИРОВКА"
	equipment_label.add_theme_font_size_override("font_size", 16)
	equipment_label.add_theme_color_override("font_color", Color(0.86, 0.72, 0.39))
	column.add_child(equipment_label)
	var flashlight_button := Button.new()
	flashlight_button.text = "ЭКИПИРОВАТЬ ФОНАРЬ"
	flashlight_button.pressed.connect(_equip_flashlight)
	column.add_child(flashlight_button)
	var detector_button := Button.new()
	detector_button.text = "ЭКИПИРОВАТЬ ДЕТЕКТОР"
	detector_button.pressed.connect(_equip_detector)
	column.add_child(detector_button)
	inventory_grid = GridContainer.new()
	inventory_grid.columns = 2
	inventory_grid.add_theme_constant_override("h_separation", 8)
	inventory_grid.add_theme_constant_override("v_separation", 8)
	column.add_child(inventory_grid)
	var callbacks: Array[Callable] = [_use_medkit, _use_food_ration, _drink_water, _show_bolts, _show_artifacts, _show_ammo]
	for callback: Callable in callbacks:
		var slot := Button.new()
		slot.custom_minimum_size = Vector2(145, 48)
		slot.pressed.connect(callback)
		inventory_grid.add_child(slot)
	_update_inventory()

func _equip_flashlight() -> void:
	if flashlight != null:
		flashlight.visible = true
	detector_enabled = false
	_update_detector_ui()
	equipment_label.text = "ЭКИПИРОВКА: ФОНАРЬ"
	hint.text = "ФОНАРЬ ЭКИПИРОВАН"

func _equip_detector() -> void:
	detector_enabled = true
	if flashlight != null:
		flashlight.visible = false
	_update_detector_ui()
	equipment_label.text = "ЭКИПИРОВКА: ДЕТЕКТОР"
	hint.text = "ДЕТЕКТОР ЭКИПИРОВАН"

func _show_bolts() -> void:
	hint.text = "БОЛТЫ: %d" % bolts

func _show_artifacts() -> void:
	hint.text = "АРТЕФАКТЫ: %d" % artifact_count

func _show_ammo() -> void:
	hint.text = "ПАТРОНЫ: %d В МАГАЗИНЕ / %d В ЗАПАСЕ" % [ammo_in_magazine, reserve_ammo]

func _update_inventory() -> void:
	if inventory_text != null:
		inventory_text.text = "АРТЕФАКТЫ: %d\nБОЛТЫ: %d\n\nПРИПАСЫ В РЮКЗАКЕ" % [artifact_count, bolts]
	if inventory_grid != null and inventory_grid.get_child_count() == 6:
		inventory_grid.get_child(0).text = "АПТЕЧКИ: %d" % medkits
		inventory_grid.get_child(1).text = "СУХПАЙКИ: %d" % food_rations
		inventory_grid.get_child(2).text = "ВОДА: %d" % water_bottles
		inventory_grid.get_child(3).text = "БОЛТЫ: %d" % bolts
		inventory_grid.get_child(4).text = "АРТЕФАКТЫ: %d" % artifact_count
		inventory_grid.get_child(5).text = "ПАТРОНЫ: %d / %d" % [ammo_in_magazine, reserve_ammo]

func _toggle_pda() -> void:
	pda_panel.visible = not pda_panel.visible
	inventory_panel.visible = false
	pause_panel.visible = false

func _toggle_inventory() -> void:
	inventory_panel.visible = not inventory_panel.visible
	pda_panel.visible = false
	pause_panel.visible = false

func _toggle_pause() -> void:
	pause_panel.visible = not pause_panel.visible
	pda_panel.visible = false
	inventory_panel.visible = false

func _physics_process(delta: float) -> void:
	if player == null or (pause_panel != null and pause_panel.visible) or (menu_panel != null and menu_panel.visible) or (settings_panel != null and settings_panel.visible) or (trader_panel != null and trader_panel.visible) or (guard_panel != null and guard_panel.visible):
		return
	_advance_world_time(delta)
	var input_vec := move_vector
	if not OS.has_feature("mobile"):
		input_vec = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var direction := (player.transform.basis * Vector3(input_vec.x, 0, input_vec.y)).normalized()
	var sprinting := sprint_enabled and stamina > 1.0 and direction.length() > 0.1
	var current_speed := SPRINT_SPEED if sprinting else PLAYER_SPEED
	if sprinting:
		stamina = max(0.0, stamina - 24.0 * delta)
	else:
		stamina = min(100.0, stamina + 15.0 * delta)
	if direction:
		player.velocity.x = direction.x * current_speed
		player.velocity.z = direction.z * current_speed
	else:
		player.velocity.x = move_toward(player.velocity.x, 0, PLAYER_SPEED)
		player.velocity.z = move_toward(player.velocity.z, 0, PLAYER_SPEED)
	if not player.is_on_floor():
		player.velocity.y -= 9.8 * delta
	elif Input.is_action_just_pressed("jump") or mobile_jump:
		player.velocity.y = 4.5
	mobile_jump = false
	player.move_and_slide()
	var horizontal_speed := Vector2(player.velocity.x, player.velocity.z).length()
	if player.is_on_floor() and horizontal_speed > 0.8:
		footstep_timer -= delta
		if footstep_timer <= 0.0 and footstep_player != null and not footstep_player.playing:
			footstep_player.play()
			footstep_timer = 0.48 if sprinting else 0.62
	else:
		footstep_timer = 0.0
	_update_detector_ui()
	_update_objective_compass()
	weapon_cooldown = max(0.0, weapon_cooldown - delta)
	var in_hazard := false
	for artifact in artifact_nodes:
		if is_instance_valid(artifact) and artifact.visible and player.global_position.distance_to(artifact.global_position) < 2.2:
			in_hazard = true
			break
	if in_hazard:
		health = max(0.0, health - 8.0 * delta)
		hazard_tick += delta
		if hazard_tick >= 1.5:
			hint.text = "ОПАСНАЯ ЗОНА! ОТОЙДИТЕ ОТ АНОМАЛИИ"
			hazard_tick = 0.0
	else:
		hazard_tick = 0.0
	health = max(0.0, health)
	if health <= 0.0:
		health = 50.0
		player.position = Vector3(0, 1.2, 12)
		player.velocity = Vector3.ZERO
		hint.text = "ВЫ ПОТЕРЯЛИ СОЗНАНИЕ. ВАС ДОСТАВИЛИ К БАЗЕ."
	_update_status_ui()

func _unhandled_input(event: InputEvent) -> void:
	if menu_panel != null and menu_panel.visible:
		return
	if settings_panel != null and settings_panel.visible:
		return
	if trader_panel != null and trader_panel.visible:
		return
	if guard_panel != null and guard_panel.visible:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if event.position.x < get_viewport().size.x * 0.42 and move_touch == -1:
				move_touch = event.index
				move_origin = event.position
				move_vector = Vector2.ZERO
			elif look_touch == -1:
				look_touch = event.index
				look_last = event.position
		else:
			if event.index == move_touch:
				move_touch = -1
				move_vector = Vector2.ZERO
			if event.index == look_touch:
				look_touch = -1
	elif event is InputEventScreenDrag:
		if event.index == move_touch:
			move_vector = ((event.position - move_origin) / 75.0).limit_length(1.0)
		elif event.index == look_touch:
			_rotate_view(event.position - look_last)
			look_last = event.position
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_rotate_view(event.relative)
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _rotate_view(delta_pos: Vector2) -> void:
	yaw -= delta_pos.x * LOOK_SENSITIVITY
	pitch = clamp(pitch - delta_pos.y * LOOK_SENSITIVITY, -1.25, 1.25)
	player.rotation.y = yaw
	camera.rotation.x = pitch


func _advance_world_time(delta: float) -> void:
	world_clock_accumulator += delta
	if world_clock_accumulator < 1.0:
		return
	game_time_minutes = fmod(game_time_minutes + 0.12 * world_clock_accumulator, 1440.0)
	world_clock_accumulator = 0.0
	_update_world_lighting()

func _update_world_lighting() -> void:
	if world_environment == null or sun_light == null or sky_material == null:
		return
	var phase := (game_time_minutes / 1440.0) * TAU
	var daylight: float = clampf(0.5 + 0.5 * sin(phase - PI * 0.5), 0.08, 1.0)
	sun_light.rotation_degrees.x = -12.0 - daylight * 48.0
	sun_light.light_energy = 0.08 + daylight * 0.72
	sun_light.light_color = Color(0.55, 0.62, 0.72).lerp(Color(0.95, 0.82, 0.62), daylight)
	world_environment.environment.ambient_light_energy = 0.16 + daylight * 0.52
	world_environment.environment.ambient_light_color = Color(0.16, 0.20, 0.27).lerp(Color(0.48, 0.49, 0.43), daylight)
	sky_material.sky_top_color = Color(0.015, 0.025, 0.06).lerp(Color(0.10, 0.16, 0.18), daylight)
	sky_material.sky_horizon_color = Color(0.06, 0.08, 0.13).lerp(Color(0.48, 0.49, 0.43), daylight)
	world_environment.environment.fog_light_color = Color(0.10, 0.13, 0.19).lerp(Color(0.55, 0.57, 0.51), daylight)
	var hour := int(game_time_minutes / 60.0)
	var minute := int(fmod(game_time_minutes, 60.0))
	if hud != null:
		hud.text = "ZONE: SURVIVAL   |   ДЕНЬ 1   %02d:%02d" % [hour, minute]

func _update_status_ui() -> void:
	if status_label == null:
		return
	status_label.text = "ЗДОРОВЬЕ: %d%%   ВЫНОСЛИВОСТЬ: %d%%" % [int(health), int(stamina)]
