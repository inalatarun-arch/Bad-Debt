extends Control
## Touch controls: virtual stick on the left half, camera drag on the right half,
## HIT and TALK buttons. A mouse works too (emulated touch), and so does WASD / E / Space.

const STICK_RADIUS := 90.0

var player: Node = null

var _stick_id := -1
var _stick_origin := Vector2.ZERO
var _stick_pos := Vector2.ZERO
var _look_id := -1
var _attack_btn: Button
var _talk_btn: Button


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_attack_btn = _make_button("HIT", -190, -190, -50, -50)
	_talk_btn = _make_button("TALK", -340, -150, -220, -50)
	_attack_btn.button_down.connect(_on_attack)
	_talk_btn.button_down.connect(_on_talk)
	_talk_btn.visible = false


func _make_button(text: String, l: float, t: float, r: float, b: float) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.focus_mode = Control.FOCUS_NONE
	btn.anchor_left = 1.0
	btn.anchor_right = 1.0
	btn.anchor_top = 1.0
	btn.anchor_bottom = 1.0
	btn.offset_left = l
	btn.offset_top = t
	btn.offset_right = r
	btn.offset_bottom = b
	btn.add_theme_font_size_override("font_size", 28)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.1, 0.12, 0.18, 0.7)
	sb.set_corner_radius_all(90)
	sb.set_border_width_all(3)
	sb.border_color = Color(0.9, 0.35, 0.5, 0.9)
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", sb)
	btn.add_theme_stylebox_override("pressed", sb)
	add_child(btn)
	return btn


func _on_attack() -> void:
	if player != null:
		player.attack()


func _on_talk() -> void:
	if player != null:
		player.try_interact()


func _over_button(pos: Vector2) -> bool:
	for b in [_attack_btn, _talk_btn]:
		if b.visible and b.get_global_rect().has_point(pos):
			return true
	return false


func _process(_delta: float) -> void:
	if player == null:
		return
	_talk_btn.visible = player.nearest != null and not GameState.input_locked
	_attack_btn.visible = not GameState.input_locked
	if GameState.input_locked and (_stick_id != -1 or _look_id != -1):
		_stick_id = -1
		_look_id = -1
		player.move_vec = Vector2.ZERO
		queue_redraw()


func _input(event: InputEvent) -> void:
	if player == null:
		return
	var touch := event as InputEventScreenTouch
	if touch != null:
		if touch.pressed:
			if _over_button(touch.position) or GameState.input_locked:
				return
			if touch.position.x < get_viewport_rect().size.x * 0.5:
				if _stick_id == -1:
					_stick_id = touch.index
					_stick_origin = touch.position
					_stick_pos = touch.position
			elif _look_id == -1:
				_look_id = touch.index
		else:
			if touch.index == _stick_id:
				_stick_id = -1
				player.move_vec = Vector2.ZERO
			if touch.index == _look_id:
				_look_id = -1
		queue_redraw()
		return
	var drag := event as InputEventScreenDrag
	if drag != null:
		if drag.index == _stick_id:
			_stick_pos = drag.position
			player.move_vec = ((_stick_pos - _stick_origin) / STICK_RADIUS).limit_length(1.0)
			queue_redraw()
		elif drag.index == _look_id:
			player.add_look(drag.relative)


func _draw() -> void:
	if _stick_id == -1:
		return
	draw_circle(_stick_origin, STICK_RADIUS, Color(1, 1, 1, 0.10))
	draw_arc(_stick_origin, STICK_RADIUS, 0.0, TAU, 40, Color(1, 1, 1, 0.35), 3.0)
	var knob := _stick_origin + (_stick_pos - _stick_origin).limit_length(STICK_RADIUS)
	draw_circle(knob, 34.0, Color(0.95, 0.4, 0.55, 0.65))
