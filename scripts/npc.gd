extends StaticBody3D
## A talkable character. The mission runner sets dialogue_node; "" means nothing to say.

const Humanoid = preload("res://scripts/humanoid.gd")
const Toon = preload("res://scripts/toon.gd")

signal interacted(npc: Node)

var npc_id := ""
var display_name := ""
var dialogue_node := ""
var prompt := "Talk"

var _rig: Dictionary
var _t := 0.0


func setup(id: String, nm: String, look: Dictionary, pos: Vector3, prompt_text: String = "Talk") -> void:
	npc_id = id
	display_name = nm
	prompt = prompt_text
	position = pos
	name = "NPC_" + id
	add_to_group("interactable")
	add_to_group("npc")
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.4
	cap.height = 1.8
	cs.shape = cap
	cs.position = Vector3(0, 0.9, 0)
	add_child(cs)
	if look.get("cat", false):
		_rig = _build_cat()
	else:
		_rig = Humanoid.build(look)
	add_child(_rig["root"])


func can_interact() -> bool:
	return dialogue_node != ""


func interact() -> void:
	interacted.emit(self)


func _process(delta: float) -> void:
	if _rig.is_empty():
		return
	_t += delta
	var root: Node3D = _rig["root"]
	if _rig.has("tail"):
		var tail: Node3D = _rig["tail"]
		tail.rotation.y = sin(_t * 1.6) * 0.5
		return
	var arm_r: Node3D = _rig["arm_r"]
	var arm_l: Node3D = _rig["arm_l"]
	arm_r.rotation.x = sin(_t * 1.3 + position.x) * 0.04
	arm_l.rotation.x = sin(_t * 1.1) * 0.04
	var player := get_tree().get_first_node_in_group("player")
	if player != null:
		var to: Vector3 = player.global_position - global_position
		to.y = 0.0
		if to.length() < 7.0 and to.length() > 0.1:
			var want := atan2(-to.x, -to.z)
			root.rotation.y = lerp_angle(root.rotation.y, want, 1.0 - exp(-4.0 * delta))


func _build_cat() -> Dictionary:
	var fur := Toon.make(Color("#15151c"))
	var root := Node3D.new()
	Toon.add_box(root, Vector3(0.28, 0.26, 0.55), Vector3(0, 0.22, 0), fur)
	Toon.add_box(root, Vector3(0.26, 0.24, 0.24), Vector3(0, 0.34, -0.3), fur)
	Toon.add_box(root, Vector3(0.07, 0.1, 0.05), Vector3(-0.08, 0.5, -0.3), fur)
	Toon.add_box(root, Vector3(0.07, 0.1, 0.05), Vector3(0.08, 0.5, -0.3), fur)
	Toon.add_box(root, Vector3(0.06, 0.06, 0.02), Vector3(0.07, 0.36, -0.43), Toon.make(Color("#ffd23a"), 1.4, false, false))
	Toon.add_box(root, Vector3(0.14, 0.05, 0.14), Vector3(0, 0.03, -0.34), Toon.make(Color("#e9e6ee")))
	var tail := Node3D.new()
	tail.position = Vector3(0, 0.3, 0.28)
	root.add_child(tail)
	Toon.add_box(tail, Vector3(0.07, 0.07, 0.42), Vector3(0, 0.1, 0.2), fur)
	return {"root": root, "tail": tail}
