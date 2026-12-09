extends CanvasLayer
## Visual-novel style dialogue box. Driven by node graphs from the mission JSON:
## { "speaker": id, "text": "...", "next": id, "choices": [{text, next, effects, requires, unless}], "effects": [...] }

signal finished
signal effects_requested(effects: Array)

var _nodes := {}
var _speakers := {}
var _current: Dictionary = {}
var _typing := false
var _shown := 0.0
var _awaiting_choice := false

var _panel: PanelContainer
var _portrait: ColorRect
var _initial: Label
var _name: Label
var _text: Label
var _choices: VBoxContainer
var _hint: Label


func _ready() -> void:
	layer = 20
	visible = false
	_panel = PanelContainer.new()
	_panel.anchor_left = 0.0
	_panel.anchor_right = 1.0
	_panel.anchor_top = 1.0
	_panel.anchor_bottom = 1.0
	_panel.offset_left = 32
	_panel.offset_right = -32
	_panel.offset_bottom = -20
	_panel.offset_top = -21
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.06, 0.1, 0.92)
	sb.set_corner_radius_all(12)
	sb.set_border_width_all(2)
	sb.border_color = Color(0.9, 0.35, 0.5, 0.85)
	sb.set_content_margin_all(16)
	_panel.add_theme_stylebox_override("panel", sb)
	_panel.gui_input.connect(_on_panel_input)
	add_child(_panel)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	_panel.add_child(row)

	_portrait = ColorRect.new()
	_portrait.custom_minimum_size = Vector2(130, 130)
	_portrait.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_child(_portrait)
	_initial = Label.new()
	_initial.set_anchors_preset(Control.PRESET_FULL_RECT)
	_initial.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_initial.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_initial.add_theme_font_size_override("font_size", 72)
	_initial.add_theme_color_override("font_color", Color(0, 0, 0, 0.55))
	_portrait.add_child(_initial)

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 6)
	row.add_child(col)
	_name = Label.new()
	_name.add_theme_font_size_override("font_size", 24)
	col.add_child(_name)
	_text = Label.new()
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(860, 84)
	_text.add_theme_font_size_override("font_size", 26)
	col.add_child(_text)
	_choices = VBoxContainer.new()
	_choices.add_theme_constant_override("separation", 8)
	col.add_child(_choices)
	_hint = Label.new()
	_hint.text = "tap to continue"
	_hint.add_theme_font_size_override("font_size", 16)
	_hint.modulate = Color(1, 1, 1, 0.45)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	col.add_child(_hint)


func play(start_id: String, nodes: Dictionary, speakers: Dictionary) -> void:
	_nodes = nodes
	_speakers = speakers
	GameState.input_locked = true
	visible = true
	_show_node(start_id)


func _show_node(id: String) -> void:
	if id == "" or not _nodes.has(id):
		_finish()
		return
	_current = _nodes[id]
	if _current.has("effects"):
		effects_requested.emit(_current["effects"])
	var sp_id: String = str(_current.get("speaker", "narrator"))
	var sp: Dictionary = _speakers.get(sp_id, {"name": sp_id, "color": "#cccccc"})
	var col := Color(str(sp.get("color", "#cccccc")))
	_portrait.color = col
	_initial.text = str(sp.get("name", "?")).substr(0, 1)
	_name.text = str(sp.get("name", ""))
	_name.add_theme_color_override("font_color", col)
	_text.text = str(_current.get("text", ""))
	_text.visible_characters = 0
	_shown = 0.0
	_typing = true
	_awaiting_choice = false
	_clear_choices()
	_hint.visible = false


func _process(delta: float) -> void:
	if not visible or not _typing:
		return
	_shown += delta * 75.0
	_text.visible_characters = int(_shown)
	if _shown >= float(_text.text.length()):
		_end_typing()


func _end_typing() -> void:
	_typing = false
	_text.visible_characters = -1
	if _current.has("choices"):
		_show_choices()
	else:
		_hint.visible = true


func _show_choices() -> void:
	_awaiting_choice = true
	var any := false
	for ch in _current["choices"]:
		var req := str(ch.get("requires", ""))
		var unless := str(ch.get("unless", ""))
		if req != "" and not GameState.has_flag(req):
			continue
		if unless != "" and GameState.has_flag(unless):
			continue
		any = true
		var b := Button.new()
		b.text = str(ch.get("text", "..."))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 24)
		b.custom_minimum_size = Vector2(0, 52)
		b.pressed.connect(_on_choice.bind(ch))
		_choices.add_child(b)
	if not any:
		_awaiting_choice = false
		_hint.visible = true


func _on_choice(ch: Dictionary) -> void:
	_awaiting_choice = false
	_clear_choices()
	if ch.has("effects"):
		effects_requested.emit(ch["effects"])
	_show_node(str(ch.get("next", "")))


func _clear_choices() -> void:
	for c in _choices.get_children():
		c.queue_free()


func _advance() -> void:
	if _typing:
		_end_typing()
		return
	if _awaiting_choice:
		return
	_show_node(str(_current.get("next", "")))


func _on_panel_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		_advance()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("interact") or event.is_action_pressed("attack"):
		_advance()
		get_viewport().set_input_as_handled()


func _finish() -> void:
	visible = false
	_current = {}
	GameState.input_locked = false
	finished.emit()
