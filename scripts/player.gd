extends CharacterBody3D
## Jun Okabe. Third-person movement, orbit camera, umbrella attack, interaction.

const Toon = preload("res://scripts/toon.gd")
const Humanoid = preload("res://scripts/humanoid.gd")
const JunModel = preload("res://scripts/art/jun_model.gd")

signal died

const WALK_SPEED := 4.0
const RUN_SPEED := 6.2
const GRAVITY := 22.0

var move_vec := Vector2.ZERO      # set by the touch stick
var cam_yaw := -PI * 0.5
var cam_pitch := -0.32
var cam_dist := 5.6
var hp := 100.0
var max_hp := 100.0
var nearest: Node = null          # nearest interactable, read by the HUD

var _cam: Camera3D
var _rig: Dictionary
var _umbrella: Node3D
var _attack_cd := 0.0
var _swing_t := -1.0
var _walk_phase := 0.0
var _facing := Vector3(1, 0, 0)


func _ready() -> void:
	add_to_group("player")
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.8
	cs.shape = cap
	cs.position = Vector3(0, 0.9, 0)
	add_child(cs)

	_rig = JunModel.build()
	if _rig.is_empty():
		_rig = Humanoid.build({
			"cloth": Color("#76729a"), "pants": Color("#5d597f"), "skin": Color("#d9a888"),
			"hair": Color("#16131c"), "glasses": true, "tie": true, "height": 0.92,
		})
	add_child(_rig["root"])
	_build_props()

	_cam = Camera3D.new()
	_cam.top_level = true
	_cam.fov = 62.0
	_cam.far = 220.0
	add_child(_cam)
	_cam.current = true
	_snap_camera()


func _build_props() -> void:
	var arm_r: Node3D = _rig["arm_r"]
	var arm_l: Node3D = _rig["arm_l"]
	# Folding umbrella, held up over the head (red canopy, dark shaft)
	_umbrella = Node3D.new()
	_umbrella.position = Vector3(0, -0.7, -0.05)
	arm_r.add_child(_umbrella)
	Toon.add_cyl(_umbrella, 0.025, 1.7, Vector3(0, 0.85, 0), Toon.make(Color("#1c1a22")))
	var canopy := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.02
	cone.bottom_radius = 0.82
	cone.height = 0.3
	cone.radial_segments = 8
	cone.rings = 1
	cone.material = Toon.make(Color("#b3222c"))
	canopy.mesh = cone
	canopy.position = Vector3(0, 1.62, 0)
	_umbrella.add_child(canopy)
	arm_r.rotation.x = 0.25
	if _rig.get("model", false):
		_carry_model_props()
		return
	# Briefcase
	Toon.add_box(arm_l, Vector3(0.12, 0.34, 0.5), Vector3(0, -0.88, 0), Toon.make(Color("#8a5a34")))


## The model's briefcase stands on the ground beside him and its umbrella is folded.
## In play he carries the briefcase in his left hand and swings the open umbrella, so move
## the briefcase into the hand and hide the folded umbrella.
func _carry_model_props() -> void:
	var arm_l: Node3D = _rig["arm_l"]
	var props: Dictionary = _rig["props"]
	var box := AABB()
	var first := true
	for n in props:
		if String(n).begins_with("briefcase"):
			var mi: MeshInstance3D = props[n]
			var a: AABB = mi.transform * mi.mesh.get_aabb()
			box = a if first else box.merge(a)
			first = false
	var centre := box.get_center()
	var top := box.end.y
	# Hand bottom is about 0.62 m below the shoulder pivot; hang the handle there, case turned
	# 90 degrees so its long side runs front to back.
	var hold := Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-0.05, -0.62 - (top - centre.y), 0.0)) \
		* Transform3D(Basis.IDENTITY, -centre)
	for n in props:
		var mi: MeshInstance3D = props[n]
		if String(n).begins_with("umbrella"):
			mi.visible = false
		elif String(n).begins_with("briefcase"):
			var t := mi.transform
			mi.get_parent().remove_child(mi)
			arm_l.add_child(mi)
			mi.transform = hold * t


func add_look(rel: Vector2) -> void:
	cam_yaw -= rel.x * 0.006
	cam_pitch = clampf(cam_pitch - rel.y * 0.004, -1.15, -0.06)


func _unhandled_input(event: InputEvent) -> void:
	if GameState.input_locked:
		return
	if event.is_action_pressed("interact"):
		try_interact()
	elif event.is_action_pressed("attack"):
		attack()
	else:
		var mm := event as InputEventMouseMotion
		if mm != null and (mm.button_mask & MOUSE_BUTTON_MASK_RIGHT) != 0:
			add_look(mm.relative)


func try_interact() -> void:
	if GameState.input_locked or nearest == null:
		return
	if nearest.has_method("interact"):
		nearest.interact()


func attack() -> void:
	if GameState.input_locked or _attack_cd > 0.0:
		return
	_attack_cd = 0.55
	_swing_t = 0.0
	get_tree().create_timer(0.14).timeout.connect(_apply_hit)


func _apply_hit() -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		var to: Vector3 = e.global_position - global_position
		to.y = 0.0
		if to.length() < 2.4 and _facing.dot(to.normalized()) > 0.1:
			e.take_hit(34.0, to.normalized())


func take_damage(amount: float) -> void:
	hp -= amount
	if hp <= 0.0:
		hp = 0.0
		died.emit()


func heal_full() -> void:
	hp = max_hp


func _physics_process(delta: float) -> void:
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if move_vec.length() > 0.05:
		input = move_vec
	if GameState.input_locked:
		input = Vector2.ZERO
	var dir := Vector3(input.x, 0.0, input.y).rotated(Vector3.UP, cam_yaw)
	var speed := RUN_SPEED if input.length() > 0.85 else WALK_SPEED
	velocity.x = move_toward(velocity.x, dir.x * speed, 45.0 * delta)
	velocity.z = move_toward(velocity.z, dir.z * speed, 45.0 * delta)
	if is_on_floor():
		velocity.y = -0.5
	else:
		velocity.y -= GRAVITY * delta
	move_and_slide()

	var flat := Vector3(velocity.x, 0.0, velocity.z)
	var root: Node3D = _rig["root"]
	if flat.length() > 0.3:
		_facing = flat.normalized()
		var want := atan2(-_facing.x, -_facing.z)
		root.rotation.y = lerp_angle(root.rotation.y, want, 1.0 - exp(-14.0 * delta))
	_animate(delta, flat.length())
	_find_nearest()


func _animate(delta: float, speed: float) -> void:
	var leg_l: Node3D = _rig["leg_l"]
	var leg_r: Node3D = _rig["leg_r"]
	var arm_l: Node3D = _rig["arm_l"]
	var arm_r: Node3D = _rig["arm_r"]
	if speed > 0.4:
		_walk_phase += speed * delta * 2.4
		var s := sin(_walk_phase) * 0.7
		leg_l.rotation.x = s
		leg_r.rotation.x = -s
		arm_l.rotation.x = -s * 0.5
	else:
		leg_l.rotation.x = lerpf(leg_l.rotation.x, 0.0, 0.2)
		leg_r.rotation.x = lerpf(leg_r.rotation.x, 0.0, 0.2)
		arm_l.rotation.x = lerpf(arm_l.rotation.x, 0.0, 0.2)
	if _attack_cd > 0.0:
		_attack_cd -= delta
	if _swing_t >= 0.0:
		_swing_t += delta
		var u := clampf(_swing_t / 0.34, 0.0, 1.0)
		arm_r.rotation.x = 0.25 + sin(u * PI) * 1.7
		if u >= 1.0:
			_swing_t = -1.0
	else:
		arm_r.rotation.x = lerpf(arm_r.rotation.x, 0.25, 0.2)


func _find_nearest() -> void:
	var best: Node = null
	var best_d := 2.6
	for n in get_tree().get_nodes_in_group("interactable"):
		if n.has_method("can_interact") and n.can_interact():
			var d := global_position.distance_to(n.global_position)
			if d < best_d:
				best_d = d
				best = n
	nearest = best


func _process(delta: float) -> void:
	var target := global_position + Vector3(0, 1.45, 0)
	var off := Vector3(sin(cam_yaw) * cos(cam_pitch), -sin(cam_pitch), cos(cam_yaw) * cos(cam_pitch)) * cam_dist
	var want := target + off
	_cam.global_position = _cam.global_position.lerp(want, 1.0 - exp(-12.0 * delta))
	_cam.look_at(target, Vector3.UP)


func _snap_camera() -> void:
	var target := global_position + Vector3(0, 1.45, 0)
	var off := Vector3(sin(cam_yaw) * cos(cam_pitch), -sin(cam_pitch), cos(cam_yaw) * cos(cam_pitch)) * cam_dist
	_cam.global_position = target + off
