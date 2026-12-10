extends Node3D

func _ready() -> void:
	_build_environment()
	_build_ground()
	_build_settlement()
	_build_trees()
	var player := preload("res://scripts/player.gd").new()
	player.name = "Player"
	player.position = Vector3(0, 0.1, 9)
	add_child(player)
	var controls := preload("res://scripts/mobile_controls.gd").new()
	controls.name = "MobileControls"
	controls.player = player
	add_child(controls)

func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.12, 0.16, 0.15)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.58, 0.62, 0.56)
	env.ambient_light_energy = 0.65
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.48, 0.54, 0.50)
	env.fog_density = 0.009
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -28, 0)
	sun.light_energy = 0.7
	sun.shadow_enabled = true
	add_child(sun)

func _build_ground() -> void:
	var body := StaticBody3D.new()
	body.name = "Ground"
	var mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(150, 150)
	mesh.mesh = plane
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.18, 0.21, 0.17)
	material.roughness = 1.0
	mesh.material_override = material
	body.add_child(mesh)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(150, 0.3, 150)
	collision.shape = shape
	collision.position.y = -0.15
	body.add_child(collision)
	add_child(body)

func _build_settlement() -> void:
	_build_house(Vector3(-12, 0, -12), Vector3(8, 5, 7), Color(0.29, 0.27, 0.23))
	_build_house(Vector3(11, 0, -18), Vector3(10, 4, 8), Color(0.31, 0.29, 0.24))
	_build_house(Vector3(20, 0, 4), Vector3(7, 5, 9), Color(0.25, 0.27, 0.25))
	_build_house(Vector3(-20, 0, 12), Vector3(9, 4, 7), Color(0.30, 0.28, 0.24))
	_build_house(Vector3(0, 0, -31), Vector3(12, 5, 8), Color(0.27, 0.26, 0.23))
	for i in range(9):
		var road := MeshInstance3D.new()
		var slab := BoxMesh.new()
		slab.size = Vector3(4.2, 0.07, 5.0)
		road.mesh = slab
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.25, 0.26, 0.24)
		road.material_override = mat
		road.position = Vector3(0, 0.04, 8 - i * 5.5)
		add_child(road)

func _build_house(pos: Vector3, size: Vector3, color: Color) -> void:
	var body := StaticBody3D.new()
	body.position = pos + Vector3(0, size.y * 0.5, 0)
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 1.0
	mesh.material_override = mat
	body.add_child(mesh)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	add_child(body)

func _build_trees() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 91742
	for i in range(55):
		var x := rng.randf_range(-62, 62)
		var z := rng.randf_range(-62, 62)
		if absf(x) < 25.0 and z > -40.0 and z < 20.0:
			continue
		_build_tree(Vector3(x, 0, z), rng.randf_range(0.8, 1.35))

func _build_tree(pos: Vector3, scale_factor: float) -> void:
	var trunk := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.14 * scale_factor
	cylinder.bottom_radius = 0.23 * scale_factor
	cylinder.height = 3.2 * scale_factor
	trunk.mesh = cylinder
	var bark := StandardMaterial3D.new()
	bark.albedo_color = Color(0.20, 0.18, 0.15)
	trunk.material_override = bark
	trunk.position = pos + Vector3(0, 1.6 * scale_factor, 0)
	add_child(trunk)
	var crown := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 1.2 * scale_factor
	sphere.height = 2.4 * scale_factor
	crown.mesh = sphere
	var leaves := StandardMaterial3D.new()
	leaves.albedo_color = Color(0.14, 0.20, 0.15)
	crown.material_override = leaves
	crown.position = pos + Vector3(0, 3.4 * scale_factor, 0)
	add_child(crown)
