extends Node
## Global game state (autoload "GameState"): debt clock, Face gauges, flags, ledger.

signal debt_changed(value: int)
signal ledger_added(text: String)
signal face_changed(faction: String, value: int)
signal objective_changed(text: String)
signal toast(text: String)
signal receipt_requested(data: Dictionary)
signal mission_completed(data: Dictionary)
signal day_changed(day: int)

const START_DEBT := 48000000
const INTEREST_RATE := 0.10
const DAYS_PER_INTEREST := 10
const DAY_SECONDS := 60.0   # real seconds per in-game day

var debt: int = START_DEBT
var clock_running := false
var day := 1
var day_timer := 0.0
var face := {"kurogane": 0, "blue_crane": 0, "police": 0, "city_hall": 0}
var flags := {}
var ledger: Array = []
var objective := ""
var input_locked := false
var time_scale_debug := 1.0   # 1 or 8, toggled from the HUD (drying time-lapse)


func _ready() -> void:
	_setup_input()


func _process(delta: float) -> void:
	if not clock_running:
		return
	day_timer += delta
	if day_timer >= DAY_SECONDS:
		day_timer -= DAY_SECONDS
		day += 1
		day_changed.emit(day)
		if day % DAYS_PER_INTEREST == 0:
			var add: int = int(round(float(debt) * INTEREST_RATE))
			debt += add
			debt_changed.emit(debt)
			toast.emit("Interest accrued: +%s" % fmt_yen(add))


func days_to_interest() -> int:
	return DAYS_PER_INTEREST - (day % DAYS_PER_INTEREST)


func fmt_yen(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	var count := 0
	for i in range(s.length() - 1, -1, -1):
		out = s[i] + out
		count += 1
		if count % 3 == 0 and i > 0:
			out = "," + out
	return ("-" if n < 0 else "") + "¥" + out


func change_debt(delta: int) -> void:
	debt = maxi(0, debt + delta)
	debt_changed.emit(debt)


func add_face(faction: String, delta: int) -> void:
	if not face.has(faction):
		return
	face[faction] = int(face[faction]) + delta
	face_changed.emit(faction, int(face[faction]))


func set_flag(flag: String, value: bool = true) -> void:
	flags[flag] = value


func has_flag(flag: String) -> bool:
	return bool(flags.get(flag, false))


func add_ledger(text: String) -> void:
	ledger.append(text)
	ledger_added.emit(text)


func set_objective(text: String) -> void:
	objective = text
	objective_changed.emit(text)


func save_game() -> bool:
	var data := {
		"debt": debt,
		"day": day,
		"clock_running": clock_running,
		"face": face,
		"flags": flags,
		"ledger": ledger,
	}
	var f := FileAccess.open("user://save.json", FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(data))
	f.close()
	return true


func _setup_input() -> void:
	_key_action("move_forward", [KEY_W, KEY_UP])
	_key_action("move_back", [KEY_S, KEY_DOWN])
	_key_action("move_left", [KEY_A, KEY_LEFT])
	_key_action("move_right", [KEY_D, KEY_RIGHT])
	_key_action("interact", [KEY_E, KEY_ENTER])
	_key_action("attack", [KEY_SPACE, KEY_J])


func _key_action(action: StringName, keys: Array) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)
