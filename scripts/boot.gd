extends Control

@onready var status_label: Label = $Center/Status
@onready var start_button: Button = $Center/StartButton

var is_loading := false

func _ready() -> void:
	get_viewport().set_content_scale_size(Vector2i(960, 540))
	status_label.text = "ГОТОВ К ВЫХОДУ В ЗОНУ"
	start_button.pressed.connect(_start_game)
	print("ZONE BOOT MENU READY")

func _start_game() -> void:
	if is_loading:
		return
	is_loading = true
	start_button.disabled = true
	start_button.text = "ЗАГРУЗКА..."
	status_label.text = "СОЗДАЁМ ИГРОВОЙ МИР"
	await get_tree().process_frame
	var packed := load("res://scenes/main.tscn") as PackedScene
	if packed == null:
		status_label.text = "ОШИБКА: НЕ НАЙДЕНА ИГРОВАЯ СЦЕНА"
		start_button.text = "ПОВТОРИТЬ"
		start_button.disabled = false
		is_loading = false
		return
	var error := get_tree().change_scene_to_packed(packed)
	if error != OK:
		status_label.text = "ОШИБКА ЗАПУСКА: " + str(error)
		start_button.text = "ПОВТОРИТЬ"
		start_button.disabled = false
		is_loading = false
