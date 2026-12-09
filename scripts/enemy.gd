extends CharacterBody3D
## Sasaki's nephew. Chases Jun, swings at him, falls over when umbrella'd.

const Humanoid = preload("res://scripts/humanoid.gd")

signal defeated(enemy: Node)

var hp := 60.0
var target: Node3D = null

var _rig: Dictionary
var _atk_cd := 1.2
var _stun := 0.0
var _knock := Vector3.ZERO
var _t := 0.0


func setup(look: Dictionary, pos: Vector3, tgt: Node3D) -> void:
	position = pos
	target = tgt
	add_to_group("enemies")
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.38
	cap.height = 1.8
	cs.shape = cap
	cs.position = Vector3(0, 0.9, 0)
	add_child(cs)
	_rig = Humanoid.build(look)
	add_child(_rig["root"])


func take_hit(dmg: float, dir: Vector3) -> void:
	hp -= dmg
	_stun = 0.4
	_knock = dir * 6.0
	if hp <= 0.0:
		remove_from_group("enemies")
		defeated.emit(self)
		queue_free()


func _physics_process(delta: float) -> void:
	if target == null:
		return
	_t += delta
	_stun = maxf(0.0, _stun - delta)
	_atk_cd -= delta
	var to := target.global_position - global_position
	to.y = 0.0
	var dist := to.length()
	var dir := to.normalized() if dist > 0.01 else Vector3.ZERO
	var root: Node3D = _rig["root"]
	if _stun > 0.0:
		velocity.x = _knock.x
		velocity.z = _knock.z
		root.rotation.z = sin(_t * 40.0) * 0.12
	else:
		root.rotation.z = 0.0
		if dist > 1.5:
			velocity.x = dir.x * 3.3
			velocity.z = dir.z * 3.3
		else:
			velocity.x = 0.0
			velocity.z = 0.0
			if _atk_cd <= 0.0 and not GameState.input_locked:
				_atk_cd = 1.3
				if target.has_method("take_damage"):
					target.take_damage(10.0)
				var arm: Node3D = _rig["arm_r"]
				arm.rotation.x = 1.6
		if dist > 0.1:
			root.rotation.y = lerp_angle(root.rotation.y, atan2(-dir.x, -dir.z), 1.0 - exp(-8.0 * delta))
	if is_on_floor():
		velocity.y = -0.5
	else:
		velocity.y -= 22.0 * delta
	if GameState.input_locked:
		velocity.x = 0.0
		velocity.z = 0.0
	move_and_slide()
	var arm_r: Node3D = _rig["arm_r"]
	arm_r.rotation.x = lerpf(arm_r.rotation.x, 0.0, 0.15)
