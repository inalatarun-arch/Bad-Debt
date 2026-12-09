extends Node
## Runs one mission from a JSON data file. All story text lives in the JSON;
## this script only interprets it (dialogue graph, effects, fight, completion).

const Enemy = preload("res://scripts/enemy.gd")

var player
var weather
var dialogue
var npcs := {}              # npc_id -> npc node
var fight_spawns: Array = []

var _data := {}
var _pending_cards: Array = []
var _fight_active := false
var _enemies_left := 0
var _start_pos := Vector3.ZERO


func load_mission(path: String) -> bool:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("Mission file not found: " + path)
		return false
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("Mission JSON is not a dictionary: " + path)
		return false
	_data = parsed
	return true


func start() -> void:
	_start_pos = player.global_position
	for id in _data.get("npcs", {}).keys():
		if npcs.has(id):
			npcs[id].dialogue_node = str(_data["npcs"][id])
			npcs[id].interacted.connect(_on_npc_interacted)
	player.died.connect(_on_player_died)
	dialogue.effects_requested.connect(apply_effects)
	dialogue.finished.connect(_on_dialogue_finished)
	GameState.set_objective(str(_data.get("objective", "")))
	_play(str(_data.get("intro", "")))


func _play(node_id: String) -> void:
	dialogue.play(node_id, _data["nodes"], _data["speakers"])


func _on_npc_interacted(npc: Node) -> void:
	if GameState.input_locked or str(npc.dialogue_node) == "":
		return
	_play(str(npc.dialogue_node))


func _on_dialogue_finished() -> void:
	if _pending_cards.size() > 0:
		var card: Dictionary = _pending_cards.pop_front()
		if card["kind"] == "receipt":
			GameState.receipt_requested.emit(card["data"])
		else:
			GameState.mission_completed.emit(card["data"])


func apply_effects(effects: Array) -> void:
	for e in effects:
		var ed: Dictionary = e
		for key in ed.keys():
			_apply_one(str(key), ed[key])


func _apply_one(key: String, v: Variant) -> void:
	match key:
		"set_flag":
			GameState.set_flag(str(v))
		"debt":
			GameState.change_debt(int(v))
		"start_clock":
			GameState.clock_running = true
		"face":
			for fac in v.keys():
				GameState.add_face(str(fac), int(v[fac]))
		"ledger":
			GameState.add_ledger(str(v))
		"objective":
			GameState.set_objective(str(v))
		"toast":
			GameState.toast.emit(str(v))
		"npc_dialogue":
			var npc_id := str(v.get("npc", ""))
			if npcs.has(npc_id):
				npcs[npc_id].dialogue_node = str(v.get("node", ""))
		"weather":
			if weather != null:
				weather.set_weather(str(v))
		"receipt":
			_pending_cards.append({"kind": "receipt", "data": v})
		"save":
			GameState.save_game()
		"start_fight":
			_start_fight()
		"complete_mission":
			var data: Dictionary = v
			var lines: Array = []
			lines.append("Debt now: " + GameState.fmt_yen(GameState.debt))
			for l in data.get("lines", []):
				lines.append(str(l))
			_pending_cards.append({"kind": "complete", "data": {
				"title": data.get("title", ""), "lines": lines, "next": data.get("next", "")}})
		_:
			push_warning("Unknown effect: " + key)


func _start_fight() -> void:
	_fight_active = true
	_spawn_enemies()


func _spawn_enemies() -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		e.remove_from_group("enemies")
		e.queue_free()
	_enemies_left = 0
	var looks := [
		{"cloth": Color("#2f8f86"), "pants": Color("#d9d2c0"), "hair": Color("#2a1f18"), "skin": Color("#d9a888")},
		{"cloth": Color("#c4572c"), "pants": Color("#3a3f4a"), "hair": Color("#101010"), "skin": Color("#d2a07f"), "cap": Color("#1b1b22")},
	]
	for i in range(fight_spawns.size()):
		var en := Enemy.new()
		en.setup(looks[i % looks.size()], fight_spawns[i], player)
		en.defeated.connect(_on_enemy_defeated)
		get_parent().add_child(en)
		_enemies_left += 1


func _on_enemy_defeated(_enemy: Node) -> void:
	_enemies_left -= 1
	if _fight_active and _enemies_left <= 0:
		_fight_active = false
		_play(str(_data.get("fight_win_node", "")))


func _on_player_died() -> void:
	if not _fight_active:
		player.heal_full()
		return
	player.heal_full()
	player.global_position = _start_pos
	player.velocity = Vector3.ZERO
	GameState.change_debt(5000)
	GameState.toast.emit("Fumiko's clinic fee: +¥5,000. She says it's cheaper than your mouth.")
	_spawn_enemies()
