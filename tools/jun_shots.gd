extends SceneTree
## Render check for Jun's model in the night street slice.
## xvfb-run godot --path . --script res://tools/jun_shots.gd -- <out_dir>

var street: Node3D
var cam := Camera3D.new()
var out := "user://"
var shots := [
	["street_follow", Vector3(-17.5, 2.6, 4.2), Vector3(-12, 1.2, 1.6)],
	["front", Vector3(-12, 1.3, -1.6), Vector3(-12, 1.0, 1.6)],
	["side", Vector3(-15.0, 1.3, 1.6), Vector3(-12, 1.0, 1.6)],
	["back", Vector3(-12, 1.4, 4.8), Vector3(-12, 1.0, 1.6)],
	["face", Vector3(-12, 1.72, 0.55), Vector3(-12, 1.66, 1.6)],
	["walk_pose", Vector3(-15.2, 1.3, 0.4), Vector3(-12, 1.0, 1.6)],
]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	street = load("res://scenes/slice_night_street.tscn").instantiate()
	root.add_child(street)
	cam.fov = 40.0
	root.add_child(cam)
	_run()


func _run() -> void:
	for i in 20:
		await process_frame
	var jun: Node3D = street.get_node("Jun")
	jun.set_physics_process(false)
	jun.rotation.y = 0.0
	jun.global_position = Vector3(-12, 0, 1.6)
	cam.make_current()
	for s in shots:
		if s[0] == "walk_pose":
			var rig: Dictionary = jun.get("_rig")
			rig["leg_l"].rotation.x = 0.55
			rig["leg_r"].rotation.x = -0.55
			rig["arm_l"].rotation.x = -0.3
		cam.global_position = s[1]
		cam.look_at(s[2])
		for i in 8:
			await process_frame
		var img := root.get_viewport().get_texture().get_image()
		img.save_png(out.path_join(s[0] + ".png"))
		print("shot ", s[0])
	quit()
