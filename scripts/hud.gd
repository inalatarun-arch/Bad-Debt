extends CanvasLayer
## HUD: objective, debt clock, health, ledger toasts, receipt card, mission-complete card,
## plus small weather buttons so the rain-to-sun drying can be watched on any device.

var player: Node = null
var weather: Node = null

var _objective: Label
var _debt: Label
var _clock: Label
var _wet: Label
var _hp: ProgressBar
var _prompt: Label
var _toast: Label
var _toast_tween: Tween
var _card: PanelContainer
var _card_title: Label
var _card_body: Label
var _card_btn: Button
var _on_card_close: Callable
var _tl_btn: Button


func _ready() -> void:
	layer = 10
	_build_left()
	_build_right()
	_build_center()
	_build_card()
	GameState.debt_changed.connect(_on_debt)
	GameState.objective_changed.connect(_on_objective)
	GameState.ledger_added.connect(_on_ledger)
	GameState.toast.connect(show_toast)
	GameState.receipt_requested.connect(_on_receipt)
	GameState.mission_completed.connect(_on_mission_completed)
	_on_debt(GameState.debt)


func _style(color: Color, border: Color = Color(0.9, 0.35, 0.5, 0.0)) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(10)
	sb.set_border_width_all(2)
	sb.border_color = border
	sb.set_content_margin_all(12)
	return sb


func _label(size: int, color: Color = Color.WHITE) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", 6)
	return l


func _build_left() -> void:
	var box := VBoxContainer.new()
	box.position = Vector2(24, 18)
	box.add_theme_constant_override("separation", 6)
	add_child(box)
	var title := _label(16, Color(0.9, 0.5, 0.65))
	title.text = "PROLOGUE  ·  RECEIPTS, PLEASE"
	box.add_child(title)
	_objective = _label(22)
	_objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_objective.custom_minimum_size = Vector2(430, 0)
	box.add_child(_objective)
	_hp = ProgressBar.new()
	_hp.custom_minimum_size = Vector2(200, 12)
	_hp.show_percentage = false
	_hp.max_value = 100.0
	_hp.value = 100.0
	box.add_child(_hp)


func _build_right() -> void:
	var panel := PanelContainer.new()
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.offset_left = -330
	panel.offset_right = -20
	panel.offset_top = 16
	panel.add_theme_stylebox_override("panel", _style(Color(0.04, 0.06, 0.1, 0.8)))
	add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	panel.add_child(box)
	var cap := _label(14, Color(0.9, 0.5, 0.65))
	cap.text = "DEBT TO KUROGANE FINANCE"
	box.add_child(cap)
	_debt = _label(34)
	box.add_child(_debt)
	_clock = _label(14, Color(0.75, 0.85, 0.9))
	box.add_child(_clock)
	_wet = _label(14, Color(0.6, 0.85, 1.0))
	box.add_child(_wet)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	box.add_child(row)
	for w in [["Rain", "rain"], ["Sun", "sun"]]:
		var b := Button.new()
		b.text = w[0]
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 16)
		b.pressed.connect(_on_weather_button.bind(w[1]))
		row.add_child(b)
	_tl_btn = Button.new()
	_tl_btn.text = "Time-lapse x8"
	_tl_btn.toggle_mode = true
	_tl_btn.focus_mode = Control.FOCUS_NONE
	_tl_btn.add_theme_font_size_override("font_size", 16)
	_tl_btn.toggled.connect(_on_timelapse)
	row.add_child(_tl_btn)


func _build_center() -> void:
	_prompt = _label(24, Color(1, 0.9, 0.6))
	_prompt.anchor_left = 0.0
	_prompt.anchor_right = 1.0
	_prompt.anchor_top = 1.0
	_prompt.anchor_bottom = 1.0
	_prompt.offset_top = -120
	_prompt.offset_bottom = -80
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_prompt)
	_toast = _label(24, Color(1, 0.95, 0.8))
	_toast.anchor_left = 0.0
	_toast.anchor_right = 1.0
	_toast.offset_top = 110
	_toast.offset_bottom = 200
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast.modulate.a = 0.0
	add_child(_toast)


func _build_card() -> void:
	_card = PanelContainer.new()
	_card.anchor_left = 0.5
	_card.anchor_right = 0.5
	_card.anchor_top = 0.5
	_card.anchor_bottom = 0.5
	_card.offset_left = -300
	_card.offset_right = 300
	_card.offset_top = -190
	_card.offset_bottom = 190
	_card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_card.grow_vertical = Control.GROW_DIRECTION_BOTH
	_card.add_theme_stylebox_override("panel", _style(Color(0.96, 0.94, 0.88, 0.97), Color(0.2, 0.2, 0.25)))
	_card.visible = false
	add_child(_card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	_card.add_child(box)
	_card_title = Label.new()
	_card_title.add_theme_font_size_override("font_size", 30)
	_card_title.add_theme_color_override("font_color", Color(0.12, 0.12, 0.16))
	_card_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_card_title)
	_card_body = Label.new()
	_card_body.add_theme_font_size_override("font_size", 22)
	_card_body.add_theme_color_override("font_color", Color(0.16, 0.16, 0.2))
	_card_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_card_body.custom_minimum_size = Vector2(560, 150)
	box.add_child(_card_body)
	_card_btn = Button.new()
	_card_btn.text = "Pocket it"
	_card_btn.focus_mode = Control.FOCUS_NONE
	_card_btn.add_theme_font_size_override("font_size", 24)
	_card_btn.pressed.connect(_close_card)
	box.add_child(_card_btn)


func _process(_delta: float) -> void:
	if player != null:
		_hp.value = float(player.hp)
		var n: Node = player.nearest
		if n != null and not GameState.input_locked:
			_prompt.text = "[E]  %s  %s" % [str(n.get("prompt")), str(n.get("display_name"))]
		else:
			_prompt.text = ""
	if GameState.clock_running:
		_clock.text = "Day %d  ·  interest +10%% in %d days" % [GameState.day, GameState.days_to_interest()]
	else:
		_clock.text = "Clock not started"
	if weather != null:
		_wet.text = "ground %d%% wet  ·  puddles %d%%" % [roundi(float(weather.wet) * 100.0), roundi(float(weather.puddle_level) * 100.0)]


func _on_debt(v: int) -> void:
	_debt.text = GameState.fmt_yen(v)


func _on_objective(text: String) -> void:
	_objective.text = text


func _on_ledger(text: String) -> void:
	show_toast("LEDGER  ·  " + text)


func show_toast(text: String) -> void:
	_toast.text = text
	_toast.modulate.a = 1.0
	if _toast_tween != null:
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.8).set_delay(4.5)


func _on_weather_button(weather_name: String) -> void:
	if weather != null:
		weather.set_weather(weather_name)


func _on_timelapse(on: bool) -> void:
	GameState.time_scale_debug = 8.0 if on else 1.0


func _on_receipt(data: Dictionary) -> void:
	_card_title.text = str(data.get("title", "RECEIPT"))
	var lines: Array = data.get("lines", [])
	var body := ""
	for l in lines:
		body += str(l) + "\n"
	body += "\n" + str(data.get("footer", ""))
	_card_body.text = body
	_card_btn.text = "Pocket it"
	_show_card(Callable())


func _on_mission_completed(data: Dictionary) -> void:
	_card_title.text = "MISSION COMPLETE\n" + str(data.get("title", ""))
	var body := ""
	for l in data.get("lines", []):
		body += str(l) + "\n"
	body += "\n" + str(data.get("next", ""))
	_card_body.text = body
	_card_btn.text = "Keep walking"
	_show_card(Callable())


func _show_card(on_close: Callable) -> void:
	_on_card_close = on_close
	_card.visible = true
	GameState.input_locked = true


func _close_card() -> void:
	_card.visible = false
	GameState.input_locked = false
	if _on_card_close.is_valid():
		_on_card_close.call()
