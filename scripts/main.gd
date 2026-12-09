extends Node3D
## Entry point. Builds the world, player, UI and starts the prologue mission.

const WeatherScript = preload("res://scripts/weather.gd")
const WorldBuilder = preload("res://scripts/world_builder.gd")
const PlayerScript = preload("res://scripts/player.gd")
const NpcScript = preload("res://scripts/npc.gd")
const HudScript = preload("res://scripts/hud.gd")
const DialogueScript = preload("res://scripts/dialogue_ui.gd")
const TouchScript = preload("res://scripts/ui_touch.gd")
const RunnerScript = preload("res://scripts/mission_runner.gd")

const MISSION_PATH := "res://data/missions/p1_receipts_please.json"


func _ready() -> void:
	var want_slice: bool = "--slice" in OS.get_cmdline_user_args()
	if OS.has_feature("web"):
		var q = JavaScriptBridge.eval("new URLSearchParams(location.search).get('slice')")
		if q != null:
			want_slice = true
	if want_slice:
		get_tree().change_scene_to_file.call_deferred("res://scenes/slice_night_street.tscn")
		return
	var weather = WeatherScript.new()
	weather.name = "Weather"
	add_child(weather)

	var anchors: Dictionary = WorldBuilder.build(self, weather)

	var player = PlayerScript.new()
	player.name = "Jun"
	player.position = anchors["player_start"]
	add_child(player)
	weather.follow = player

	var npcs := {}
	npcs["fumiko"] = _npc("fumiko", "Fumiko", anchors["fumiko"], {
		"cloth": Color("#8a4a3a"), "pants": Color("#3a3a4a"), "hair": Color("#d9d9de"),
		"skin": Color("#d6a483"), "apron": true, "height": 0.82})
	npcs["interest"] = _npc("interest", "Interest (cat)", anchors["interest"], {"cat": true}, "Pet")
	npcs["kenta"] = _npc("kenta", "Kenta", anchors["kenta"], {
		"cloth": Color("#e0b43a"), "pants": Color("#3f5a8a"), "hair": Color("#3a2a1a"),
		"skin": Color("#d9a888"), "cap": Color("#1f6f5a"), "height": 0.9})
	npcs["sasaki"] = _npc("sasaki", "Old Sasaki", anchors["sasaki"], {
		"cloth": Color("#e9e4d4"), "pants": Color("#2c4a5a"), "hair": Color("#cfcfd6"),
		"skin": Color("#cf9f7c"), "apron": true, "bald": true, "height": 0.9})

	var hud = HudScript.new()
	hud.player = player
	hud.weather = weather
	add_child(hud)

	var dialogue = DialogueScript.new()
	add_child(dialogue)

	var touch_layer := CanvasLayer.new()
	touch_layer.layer = 5
	add_child(touch_layer)
	var touch = TouchScript.new()
	touch.player = player
	touch_layer.add_child(touch)

	var runner = RunnerScript.new()
	runner.name = "MissionRunner"
	runner.player = player
	runner.weather = weather
	runner.dialogue = dialogue
	runner.npcs = npcs
	runner.fight_spawns = anchors["fight_spawns"]
	add_child(runner)
	if runner.load_mission(MISSION_PATH):
		runner.start()
	print("BAD DEBT: ready")


func _npc(id: String, nm: String, pos: Vector3, look: Dictionary, prompt: String = "Talk") -> Node:
	var n = NpcScript.new()
	n.setup(id, nm, look, pos, prompt)
	add_child(n)
	return n
