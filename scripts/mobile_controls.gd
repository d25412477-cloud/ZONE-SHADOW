extends Control

var player: CharacterBody3D
var move_finger := -1
var look_finger := -1
var sprint_finger := -1
var move_origin := Vector2.ZERO
var move_vector := Vector2.ZERO
var sprint_radius := 48.0
var joystick_radius := 68.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _input(event: InputEvent) -> void:
	var screen := get_viewport_rect().size
	if event is InputEventScreenTouch:
		if event.pressed:
			if event.position.x < screen.x * 0.48 and event.position.y > screen.y * 0.48 and move_finger == -1:
				move_finger = event.index
				move_origin = Vector2(118, screen.y - 128)
				_update_move(event.position)
			elif event.position.x > screen.x * 0.78 and event.position.y > screen.y * 0.72 and sprint_finger == -1:
				sprint_finger = event.index
				if player: player.set_sprinting(true)
			elif event.position.x >= screen.x * 0.48 and look_finger == -1:
				look_finger = event.index
		else:
			if event.index == move_finger:
				move_finger = -1
				move_vector = Vector2.ZERO
				if player: player.set_touch_move(Vector2.ZERO)
			if event.index == look_finger:
				look_finger = -1
			if event.index == sprint_finger:
				sprint_finger = -1
				if player: player.set_sprinting(false)
			queue_redraw()
	elif event is InputEventScreenDrag:
		if event.index == move_finger:
			_update_move(event.position)
		elif event.index == look_finger and player:
			player.apply_touch_look(event.relative)
		queue_redraw()

func _update_move(position: Vector2) -> void:
	move_vector = ((position - move_origin) / joystick_radius).limit_length(1.0)
	if player:
		player.set_touch_move(move_vector)
	queue_redraw()

func _draw() -> void:
	var screen := get_viewport_rect().size
	var center := Vector2(118, screen.y - 128)
	draw_circle(center, joystick_radius, Color(0.04, 0.06, 0.05, 0.30))
	draw_arc(center, joystick_radius, 0.0, TAU, 48, Color(0.82, 0.86, 0.78, 0.52), 2.0)
	draw_circle(center + move_vector * joystick_radius, 29.0, Color(0.76, 0.80, 0.72, 0.48))
	var run_center := Vector2(screen.x - 84, screen.y - 94)
	draw_circle(run_center, sprint_radius, Color(0.04, 0.06, 0.05, 0.36))
	draw_arc(run_center, sprint_radius, 0.0, TAU, 40, Color(0.88, 0.90, 0.82, 0.62), 2.0)
	draw_string(ThemeDB.fallback_font, run_center + Vector2(-23, 6), "RUN", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.96, 0.96, 0.90))
	draw_string(ThemeDB.fallback_font, Vector2(20, 32), "SHADOW ZONE  |  TEST BUILD", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.88, 0.90, 0.82, 0.82))
