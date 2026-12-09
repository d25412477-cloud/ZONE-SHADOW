extends Node3D

const PLAYER_SPEED := 5.0
const SPRINT_SPEED := 7.2
const LOOK_SENSITIVITY := 0.004
var player: CharacterBody3D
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
var mutants: Array[Node3D] = []
var ammo := 12
var reserve_ammo := 36
var ammo_caches: Array[Node3D] = []
var weapon_cooldown := 0.0
var flashlight: SpotLight3D
var artifact_count := 0
var inventory_text: Label
var extraction_node: Node3D
var mission_complete := false
var quest_label: Label
var status_label: Label
var health := 100.0
var stamina := 100.0
var medkits := 1
var bolts := 10
var trader_node: Node3D
var trader_panel: PanelContainer
var trader_text: Label
var sprint_enabled := false
var hazard_tick := 0.0
const SAVE_PATH := "user://zone_shadow_save.cfg"

func _ready() -> void:
	_build_world()
	_build_player()
	_build_hud()
	_show_main_menu()

func _build_world() -> void:
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.10, 0.16, 0.18)
	sky_mat.sky_horizon_color = Color(0.48, 0.49, 0.43)
	sky_mat.ground_bottom_color = Color(0.12, 0.13, 0.11)
	sky_mat.ground_horizon_color = Color(0.40, 0.40, 0.34)
	env.sky.sky_material = sky_mat
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.48, 0.49, 0.43)
	env.ambient_light_energy = 0.65
	env.fog_enabled = true
	env.fog_light_color = Color(0.55, 0.57, 0.51)
	env.fog_density = 0.009
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.light_color = Color(0.78, 0.75, 0.62)
	sun.light_energy = 0.65
	add_child(sun)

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
	_build_world_details()
	_build_bolt_caches()
	_build_mutants()
	_build_ammo_caches()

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

func _build_ammo_caches() -> void:
	_make_ammo_cache(Vector3(10, 0.55, -43))
	_make_ammo_cache(Vector3(-25, 0.55, 15))

func _make_ammo_cache(pos: Vector3) -> void:
	var pickup := Node3D.new()
	pickup.position = pos
	var box := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.55, 0.32, 0.75)
	box.mesh = mesh
	box.material_override = _material(Color(0.36, 0.39, 0.28))
	pickup.add_child(box)
	var stripe := MeshInstance3D.new()
	var stripe_mesh := BoxMesh.new()
	stripe_mesh.size = Vector3(0.58, 0.08, 0.78)
	stripe.mesh = stripe_mesh
	stripe.position.y = 0.08
	stripe.material_override = _material(Color(0.72, 0.62, 0.30))
	pickup.add_child(stripe)
	add_child(pickup)
	ammo_caches.append(pickup)

func _build_mutants() -> void:
	_make_mutant(Vector3(13, 0, -27))
	_make_mutant(Vector3(-22, 0, 39))

func _make_mutant(pos: Vector3) -> void:
	var creature := Node3D.new()
	creature.name = "ZoneCreature"
	creature.position = pos
	creature.set_meta("health", 3)
	var body := MeshInstance3D.new()
	var body_mesh := SphereMesh.new()
	body_mesh.radius = 0.72
	body_mesh.height = 1.45
	body.mesh = body_mesh
	body.position.y = 0.72
	body.scale = Vector3(1.0, 0.72, 1.35)
	body.material_override = _material(Color(0.28, 0.31, 0.22))
	creature.add_child(body)
	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.38
	head.mesh = head_mesh
	head.position = Vector3(0, 1.05, -0.72)
	head.material_override = _material(Color(0.36, 0.34, 0.25))
	creature.add_child(head)
	for side in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		var eye_mesh := SphereMesh.new()
		eye_mesh.radius = 0.075
		eye.mesh = eye_mesh
		eye.position = Vector3(side * 0.2, 1.12, -1.04)
		var eye_mat := StandardMaterial3D.new()
		eye_mat.albedo_color = Color(0.9, 0.25, 0.08)
		eye_mat.emission_enabled = true
		eye_mat.emission = Color(0.5, 0.08, 0.02)
		eye.material_override = eye_mat
		creature.add_child(eye)
	add_child(creature)
	mutants.append(creature)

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

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.name = "HUD"
	hud_layer = layer
	add_child(layer)

	hud = Label.new()
	hud.position = Vector2(22, 16)
	hud.add_theme_font_size_override("font_size", 20)
	hud.add_theme_color_override("font_color", Color(0.88, 0.88, 0.75))
	hud.text = "ZONE: SHADOW   |   ДЕНЬ 1   08:14"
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
	_update_status_ui()
	_update_quest_ui()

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
	_make_hud_button(layer, "ФОНАРЬ", 1.0, 1.0, -250, -315, -150, -275, _toggle_flashlight)
	_make_hud_button(layer, "ОГОНЬ", 1.0, 1.0, -145, -315, -25, -275, _fire_weapon)
	_make_hud_button(layer, "ПЕРЕЗАРЯДКА", 1.0, 1.0, -250, -375, -105, -335, _reload_weapon)

	pda_panel = _make_info_panel(layer, "КПК  /  КАРТА ЗОНЫ", "СВАЛКА\n\nТекущее положение: окраина деревни\n\nЗадание: найти следы сталкеров.\nОпасность: неизвестна.")
	inventory_panel = _make_info_panel(layer, "РЮКЗАК", "СНАРЯЖЕНИЕ\n\nПистолет: нет\nПатроны: 0\nАптечки: 1\nБолты: 5\n\nВес: 4.2 / 30 кг")
	pause_panel = _make_info_panel(layer, "ПАУЗА", "ИГРА ПРИОСТАНОВЛЕНА\n\nНажмите «ПРОДОЛЖИТЬ», чтобы вернуться в Зону.")
	pda_panel.visible = false
	inventory_panel.visible = false
	pause_panel.visible = false
	settings_panel = _make_info_panel(layer, "НАСТРОЙКИ", "УПРАВЛЕНИЕ: сенсорное\nГРАФИКА: совместимый режим\nКАМЕРА: от первого лица\n\nНастройки графики можно будет расширить позже.")
	settings_panel.visible = false
	trader_panel = _make_info_panel(layer, "ТОРГОВЕЦ", "СТАЛКЕР: Есть что обменять?\\n\\nТорговец: Аптечка стоит 5 болтов.")
	trader_panel.visible = false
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
	title.text = "ZONE: SHADOW"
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
	move_vector = Vector2.ZERO

func _start_new_game() -> void:
	player.position = Vector3(0, 1.2, 12)
	artifact_count = 0
	health = 100.0
	stamina = 100.0
	medkits = 1
	bolts = 10
	ammo = 12
	reserve_ammo = 36
	sprint_enabled = false
	for mutant in mutants:
		mutant.visible = true
		mutant.set_meta("health", 3)
	mission_complete = false
	extraction_node.visible = false
	for artifact in artifact_nodes:
		artifact.visible = true
	for cache in bolt_caches:
		cache.visible = true
	for cache in ammo_caches:
		cache.visible = true
	_update_inventory()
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
	for i in range(ammo_caches.size()):
		ammo_caches[i].visible = not save.get_value("ammo_caches", "collected_" + str(i), false)
	yaw = save.get_value("player", "yaw", 0.0)
	pitch = save.get_value("player", "pitch", 0.0)
	artifact_count = save.get_value("player", "artifacts", 0)
	mission_complete = save.get_value("player", "mission_complete", false)
	health = save.get_value("player", "health", 100.0)
	stamina = save.get_value("player", "stamina", 100.0)
	medkits = save.get_value("player", "medkits", 1)
	bolts = save.get_value("player", "bolts", 10)
	ammo = save.get_value("player", "ammo", 12)
	reserve_ammo = save.get_value("player", "reserve_ammo", 36)
	for i in range(mutants.size()):
		mutants[i].visible = not save.get_value("mutants", "defeated_" + str(i), false)
	extraction_node.visible = artifact_count >= 3 and not mission_complete
	_update_inventory()
	_update_quest_ui()
	_update_status_ui()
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
	save.set_value("player", "ammo", ammo)
	save.set_value("player", "reserve_ammo", reserve_ammo)
	for i in range(mutants.size()):
		save.set_value("mutants", "defeated_" + str(i), not mutants[i].visible)
	for i in range(artifact_nodes.size()):
		save.set_value("artifacts", "collected_" + str(i), not artifact_nodes[i].visible)
	for i in range(bolt_caches.size()):
		save.set_value("caches", "collected_" + str(i), not bolt_caches[i].visible)
	for i in range(ammo_caches.size()):
		save.set_value("ammo_caches", "collected_" + str(i), not ammo_caches[i].visible)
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

func _reload_weapon() -> void:
	if ammo >= 12:
		hint.text = "МАГАЗИН УЖЕ ПОЛОН"
		return
	if reserve_ammo <= 0:
		hint.text = "НЕТ ЗАПАСНЫХ ПАТРОНОВ"
		return
	var needed := 12 - ammo
	var loaded := min(needed, reserve_ammo)
	ammo += loaded
	reserve_ammo -= loaded
	_update_inventory()
	hint.text = "ПЕРЕЗАРЯДКА: +%d ПАТРОНОВ" % loaded

func _toggle_flashlight() -> void:
	flashlight.visible = not flashlight.visible
	hint.text = "ФОНАРЬ ВКЛЮЧЁН" if flashlight.visible else "ФОНАРЬ ВЫКЛЮЧЕН"

func _fire_weapon() -> void:
	if weapon_cooldown > 0.0:
		return
	if ammo <= 0:
		hint.text = "НЕТ ПАТРОНОВ"
		return
	ammo -= 1
	weapon_cooldown = 0.32
	var target: Node3D = null
	var best_distance := 22.0
	var forward := -camera.global_transform.basis.z
	for mutant in mutants:
		if not mutant.visible:
			continue
		var offset := mutant.global_position + Vector3(0, 0.8, 0) - camera.global_position
		var distance := offset.length()
		if distance < best_distance and forward.dot(offset.normalized()) > 0.94:
			target = mutant
			best_distance = distance
	if target != null:
		var hp := int(target.get_meta("health", 3)) - 1
		target.set_meta("health", hp)
		if hp <= 0:
			target.visible = false
			bolts += 4
			hint.text = "УГРОЗА УСТРАНЕНА. НАЙДЕНО 4 БОЛТА."
		else:
			hint.text = "ПОПАДАНИЕ! ЦЕЛЬ ЕЩЁ АКТИВНА."
	else:
		hint.text = "ВЫСТРЕЛ. ЦЕЛЬ НЕ ОБНАРУЖЕНА."
	_update_inventory()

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
	var nearest_ammo_cache: Node3D = null
	var ammo_cache_distance := 3.0
	for cache in ammo_caches:
		if cache.visible:
			var ammo_d := player.global_position.distance_to(cache.global_position)
			if ammo_d < ammo_cache_distance:
				nearest_ammo_cache = cache
				ammo_cache_distance = ammo_d
	if nearest_ammo_cache != null:
		nearest_ammo_cache.visible = false
		reserve_ammo += 12
		_update_inventory()
		hint.text = "НАЙДЕНЫ ПАТРОНЫ: +12 В ЗАПАС"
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
		hint.text = "В ЯЩИКЕ НАЙДЕНО 5 БОЛТОВ"
		return
	var nearest: Node3D = null
	var nearest_distance := 3.5
	for artifact in artifact_nodes:
		if is_instance_valid(artifact) and artifact.visible:
			var distance := player.global_position.distance_to(artifact.global_position)
			if distance < nearest_distance:
				nearest = artifact
				nearest_distance = distance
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

func _update_quest_ui() -> void:
	if quest_label == null:
		return
	if mission_complete:
		quest_label.text = "МИССИЯ ЗАВЕРШЕНА"
	elif artifact_count >= 3:
		quest_label.text = "ЦЕЛЬ: добраться до маяка"
	else:
		quest_label.text = "ЦЕЛЬ: найти артефакты\nНАЙДЕНО: %d / 3" % artifact_count
	if pda_panel != null:
		var pda_text := pda_panel.get_child(0).get_child(1) as Label
		if mission_complete:
			pda_text.text = "СВАЛКА\n\nМиссия выполнена. Вы добрались до точки эвакуации.\n\nСтатус: успешно."
		elif artifact_count >= 3:
			pda_text.text = "СВАЛКА\n\nВсе 3 артефакта найдены.\n\nСледующая цель: добраться до синего маяка на севере."
		else:
			pda_text.text = "СВАЛКА\n\nНайдено артефактов: %d / 3\n\nЗадание: исследовать деревню и найти артефакты." % artifact_count

func _update_inventory() -> void:
	if inventory_text != null:
		inventory_text.text = "СНАРЯЖЕНИЕ\n\nАртефакты: %d\nОружие: ПМ\nПатроны: %d / %d\nАптечки: %d\nБолты: %d\n\nВес: 4.2 / 30 кг" % [artifact_count, ammo, reserve_ammo, medkits, bolts]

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
	weapon_cooldown = max(0.0, weapon_cooldown - delta)
	if player == null or (pause_panel != null and pause_panel.visible) or (menu_panel != null and menu_panel.visible) or (settings_panel != null and settings_panel.visible) or (trader_panel != null and trader_panel.visible):
		return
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
	for mutant in mutants:
		if not mutant.visible:
			continue
		var to_player := player.global_position - mutant.global_position
		var distance_to_player := to_player.length()
		if distance_to_player < 18.0 and distance_to_player > 1.5:
			mutant.global_position += to_player.normalized() * 1.7 * delta
			mutant.look_at(Vector3(player.global_position.x, mutant.global_position.y, player.global_position.z))
		elif distance_to_player <= 1.5:
			health = max(0.0, health - 13.0 * delta)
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
