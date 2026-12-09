extends Node3D
## Art vertical slice: a Japanese street at night, third-person, with the anime shading stack.
## Buildings, car and street furniture here are PLACEHOLDER geometry that show the shading,
## ink, lighting and post systems. Real models drop into the slots in assets/registry.json.

const AM = preload("res://scripts/art/anime_materials.gd")
const LP = preload("res://scripts/art/lighting_presets.gd")
const Reg = preload("res://scripts/art/asset_registry.gd")
const Toon = preload("res://scripts/toon.gd")
const PlayerScript = preload("res://scripts/player.gd")
const TouchScript = preload("res://scripts/ui_touch.gd")
const POST_SHADER := preload("res://shaders/anime/anime_post.gdshader")

const STREET_MIN := -36.0
const STREET_MAX := 96.0
const ROAD_HALF := 4.5
const WALK_W := 2.6

var env := Environment.new()
var sun := DirectionalLight3D.new()
var post_mat := ShaderMaterial.new()
var player: Node3D
var rain: GPUParticles3D
var facades: Array = []
var sign_mats: Array = []     # [material, base emission]
var lamps: Array = []         # [OmniLight3D, base energy]
var reflections: Array = []   # [material, base energy]
var preset_id := "deep_blue_night"
var info: Label
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 1995
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--preset="):
			preset_id = a.substr(9)
	if OS.has_feature("web"):
		var q = JavaScriptBridge.eval("new URLSearchParams(location.search).get('preset')")
		if q is String and LP.P.has(q):
			preset_id = q
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	add_child(sun)
	post_mat.shader = POST_SHADER

	_build_street()
	_build_skyline()
	_build_player()
	_build_rain()
	_build_post_and_ui()
	_apply(preset_id)
	print("BAD DEBT SLICE: ready preset=", preset_id, " slots=", Reg.status())


# ---------------------------------------------------------------- street

func _build_street() -> void:
	var asphalt := AM.toon(Color("#2b3040"), 0.0, true, "asphalt")
	var walk_mat := AM.toon(Color("#6b6f80"), 0.0, true, "concrete")
	var span := STREET_MAX - STREET_MIN
	var cx := (STREET_MAX + STREET_MIN) * 0.5
	Toon.add_box(self, Vector3(span, 0.5, ROAD_HALF * 2.0), Vector3(cx, -0.25, 0), asphalt, true)
	for side in [-1.0, 1.0]:
		Toon.add_box(self, Vector3(span, 0.15, WALK_W), Vector3(cx, 0.075, side * (ROAD_HALF + WALK_W * 0.5)), walk_mat, true)
	# ground behind the sidewalks so nothing floats
	Toon.add_box(self, Vector3(span, 0.4, 60.0), Vector3(cx, -0.45, 0), AM.toon(Color("#1d2030"), 0.0, true, "concrete"), false)

	_road_markings()
	_buildings()
	_lamps_and_poles()
	_vending_row()
	_guardrails()
	_parked_car()


func _instances(mesh: Mesh, xforms: Array) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	add_child(mmi)


func _road_markings() -> void:
	var white := AM.toon(Color("#d8dae6"), 0.0, true, "default")
	var dash := BoxMesh.new()
	dash.size = Vector3(3.0, 0.02, 0.16)
	dash.material = white
	var xs: Array = []
	var x := STREET_MIN + 2.0
	while x < STREET_MAX:
		xs.append(Transform3D(Basis(), Vector3(x, 0.012, 0)))
		x += 6.0
	_instances(dash, xs)
	var stripe := BoxMesh.new()
	stripe.size = Vector3(3.6, 0.02, 0.5)
	stripe.material = white
	var zs: Array = []
	for i in 9:
		zs.append(Transform3D(Basis(), Vector3(34.0, 0.014, -4.0 + i * 1.0)))
	_instances(stripe, zs)


func _buildings() -> void:
	var walls := [Color("#8d8f98"), Color("#a59f94"), Color("#7d8590"), Color("#9a8f86"), Color("#6f7a86"), Color("#b1a99c")]
	var shops := [Color("#ff4f8a"), Color("#3fe0ff"), Color("#ffb03a"), Color("#ff3b3b"), Color("#9a6bff")]
	var slot_used := false
	for side in [-1.0, 1.0]:
		var x := STREET_MIN
		while x < STREET_MAX - 8.0:
			var w := _rng.randf_range(8.0, 14.0)
			var h := _rng.randf_range(14.0, 30.0)
			var d := 12.0
			var zc: float = side * (ROAD_HALF + WALK_W + 0.2 + d * 0.5)
			var pos := Vector3(x + w * 0.5, h * 0.5, zc)
			var real: Node3D = null
			if not slot_used and side > 0.0 and x > 0.0:
				real = Reg.try_instance("convenience_store")
				slot_used = real != null
			if real != null:
				real.position = Vector3(pos.x, 0.0, pos.z)
				if side < 0.0:
					real.rotation.y = PI
				add_child(real)
			else:
				var mat := AM.facade(walls[_rng.randi() % walls.size()], h, _rng.randf_range(0.0, 50.0), shops[_rng.randi() % shops.size()])
				facades.append(mat)
				var mi := Toon.add_box(self, Vector3(w, h, d), pos, mat, true)
				mi.name = "PLACEHOLDER_building"
				if _rng.randf() < 0.55:
					_blade_sign(Vector3(x + _rng.randf_range(1.0, w - 1.0), 0, side * (ROAD_HALF + WALK_W - 0.3)), side)
			x += w + _rng.randf_range(0.4, 1.6)


func _blade_sign(base: Vector3, side: float) -> void:
	var cols := [Color("#ff4f8a"), Color("#3fe0ff"), Color("#ffb03a"), Color("#ff3b3b")]
	var txt := ["ラーメン", "居酒屋", "カラオケ", "パチンコ", "薬", "喫茶", "麻雀"]
	var c: Color = cols[_rng.randi() % cols.size()]
	var y := _rng.randf_range(4.5, 8.0)
	var m := AM.toon(c, 1.0, false)
	sign_mats.append([m, 1.0])
	var box := Toon.add_box(self, Vector3(0.18, 2.6, 0.9), Vector3(base.x, y, base.z), m)
	var l := Label3D.new()
	l.text = "\n".join(txt[_rng.randi() % txt.size()].split(""))
	l.font_size = 64
	l.pixel_size = 0.0085
	l.outline_size = 0
	l.modulate = Color("#10101a")
	l.shaded = false
	l.position = Vector3(0.1, 0, 0)
	l.rotation.y = PI * 0.5
	box.add_child(l)
	var l2 := l.duplicate() as Label3D
	l2.position = Vector3(-0.1, 0, 0)
	l2.rotation.y = -PI * 0.5
	box.add_child(l2)
	_streak(Vector3(base.x, 0, side * 2.0), c, 4.5)


func _streak(at: Vector3, c: Color, length: float) -> void:
	var q := QuadMesh.new()
	q.size = Vector2(1.6, length)
	var m := AM.reflection(c, 0.0)
	reflections.append([m, 0.8])
	q.material = m
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.rotation_degrees = Vector3(-90, 0, 0)
	mi.position = Vector3(at.x, 0.03, at.z)
	add_child(mi)


func _lamps_and_poles() -> void:
	var metal := AM.inked(Color("#4b5068"), "metal", 0.0, 1.2, 0.8)
	var bulb := AM.toon(Color("#ffd9a0"), 2.2, false)
	sign_mats.append([bulb, 2.2])
	var n := 0
	var x := STREET_MIN + 6.0
	while x < STREET_MAX:
		for side in [-1.0, 1.0]:
			var zp: float = side * (ROAD_HALF + 0.35)
			Toon.add_cyl(self, 0.07, 6.5, Vector3(x, 3.25, zp), metal)
			var arm := Toon.add_box(self, Vector3(0.1, 0.1, 1.8), Vector3(x, 6.45, zp - side * 0.85), metal)
			var head := Toon.add_box(self, Vector3(0.45, 0.12, 0.8), Vector3(x, 6.35, zp - side * 1.6), bulb)
			head.name = "lamp_head"
			if n < 6:
				var o := OmniLight3D.new()
				o.light_color = Color("#ffc98a")
				o.omni_range = 16.0
				o.light_energy = 2.4
				o.position = Vector3(x, 5.8, zp - side * 1.6)
				add_child(o)
				lamps.append([o, 2.4])
				_streak(Vector3(x, 0, zp - side * 2.6), Color("#ffb86a"), 7.0)
				n += 1
		x += 22.0
	# utility poles + sagging wires on the north side
	var pole_mat := AM.toon(Color("#3c3a40"), 0.0, true, "concrete")
	var pts: Array = []
	x = STREET_MIN + 10.0
	while x < STREET_MAX:
		var zp := -(ROAD_HALF + WALK_W - 0.6)
		Toon.add_cyl(self, 0.13, 10.0, Vector3(x, 5.0, zp), pole_mat)
		Toon.add_box(self, Vector3(0.12, 0.12, 2.4), Vector3(x, 9.2, zp), pole_mat)
		Toon.add_cyl(self, 0.28, 0.9, Vector3(x + 0.35, 8.1, zp), pole_mat)
		pts.append(Vector3(x, 9.2, zp))
		x += 26.0
	var wire := StandardMaterial3D.new()
	wire.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wire.albedo_color = Color("#06070c")
	var im := ImmediateMesh.new()
	for dz in [-1.1, 0.0, 1.1]:
		for i in range(pts.size() - 1):
			im.surface_begin(Mesh.PRIMITIVE_LINE_STRIP, wire)
			for s in range(13):
				var t := s / 12.0
				var p: Vector3 = pts[i].lerp(pts[i + 1], t)
				p.y -= sin(t * PI) * 1.1
				p.z += dz
				im.surface_add_vertex(p)
			im.surface_end()
	var wi := MeshInstance3D.new()
	wi.mesh = im
	add_child(wi)


func _vending_row() -> void:
	var cols := [Color("#d6322e"), Color("#2f6fd6"), Color("#e8e8ee"), Color("#d6322e")]
	var x := 4.0
	for i in 4:
		var body := AM.inked(cols[i], "metal", 0.0, 1.4, 1.0)
		var z := ROAD_HALF + WALK_W + 0.55
		var mi := Toon.add_box(self, Vector3(0.9, 1.9, 0.75), Vector3(x + i * 1.0, 1.1, z), body, true)
		var panel := AM.toon(Color("#bfe8ff"), 1.8, false)
		sign_mats.append([panel, 1.8])
		Toon.add_box(self, Vector3(0.7, 1.1, 0.04), Vector3(x + i * 1.0, 1.35, z - 0.4), panel)
	_streak(Vector3(x + 1.5, 0, 3.4), Color("#9fdcff"), 3.0)


func _guardrails() -> void:
	var rail := AM.inked(Color("#c9ccd8"), "metal", 0.0, 1.0, 0.6)
	var post := CylinderMesh.new()
	post.top_radius = 0.035
	post.bottom_radius = 0.035
	post.height = 0.85
	post.radial_segments = 6
	post.rings = 1
	post.material = AM.toon(Color("#c9ccd8"), 0.0, true, "metal")
	var xs: Array = []
	var x := STREET_MIN
	while x < STREET_MAX:
		if x < 31.0 or x > 37.0:
			for side in [-1.0, 1.0]:
				xs.append(Transform3D(Basis(), Vector3(x, 0.15 + 0.425, side * (ROAD_HALF + 0.02))))
		x += 2.0
	_instances(post, xs)
	for side in [-1.0, 1.0]:
		Toon.add_box(self, Vector3(31.0 - STREET_MIN, 0.06, 0.05), Vector3((31.0 + STREET_MIN) * 0.5, 0.88, side * (ROAD_HALF + 0.02)), rail)
		Toon.add_box(self, Vector3(STREET_MAX - 37.0, 0.06, 0.05), Vector3((STREET_MAX + 37.0) * 0.5, 0.88, side * (ROAD_HALF + 0.02)), rail)


func _parked_car() -> void:
	var real := Reg.try_instance("car_hero")
	if real != null:
		real.position = Vector3(14.0, 0.0, -2.6)
		add_child(real)
		return
	var car := Node3D.new()
	car.name = "PLACEHOLDER_car"
	car.position = Vector3(14.0, 0.0, -2.7)
	add_child(car)
	var paint := AM.inked(Color("#b3222c"), "metal", 0.0, 1.5, 1.0)
	var glass := AM.inked(Color("#1b2438"), "glass", 0.0, 1.2, 1.0)
	var dark := AM.inked(Color("#14141a"), "default", 0.0, 1.2, 1.0)
	Toon.add_box(car, Vector3(4.0, 0.7, 1.7), Vector3(0, 0.65, 0), paint)
	Toon.add_box(car, Vector3(2.2, 0.62, 1.55), Vector3(-0.2, 1.28, 0), glass)
	Toon.add_box(car, Vector3(2.0, 0.08, 1.45), Vector3(-0.2, 1.62, 0), paint)
	for sx in [-1.25, 1.25]:
		for sz in [-0.82, 0.82]:
			Toon.add_cyl(car, 0.33, 0.24, Vector3(sx, 0.33, sz), dark, Vector3(PI * 0.5, 0, 0))
	var head := AM.toon(Color("#fff2c8"), 2.4, false)
	var tail := AM.toon(Color("#ff2a2a"), 2.0, false)
	sign_mats.append([head, 2.4])
	sign_mats.append([tail, 2.0])
	for sz in [-0.6, 0.6]:
		Toon.add_box(car, Vector3(0.06, 0.18, 0.34), Vector3(2.02, 0.75, sz), head)
		Toon.add_box(car, Vector3(0.06, 0.16, 0.36), Vector3(-2.02, 0.78, sz), tail)
	_streak(Vector3(16.5, 0, -2.7), Color("#ff3030"), 3.5)


func _build_skyline() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for i in 16:
		var w := rng.randf_range(10.0, 22.0)
		var h := rng.randf_range(35.0, 90.0)
		var z := rng.randf_range(-45.0, 45.0)
		var mat := AM.facade(Color("#4a5268"), h, rng.randf_range(0, 40), Color("#ff4f8a"))
		mat.set_shader_parameter("cell", Vector2(3.4, 3.6))
		mat.set_shader_parameter("lit_ratio", 0.4)
		facades.append(mat)
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(w, h, w)
		bm.material = mat
		mi.mesh = bm
		mi.position = Vector3(STREET_MAX + 30.0 + rng.randf_range(0, 40), h * 0.5, z)
		mi.name = "PLACEHOLDER_distant_tower"
		add_child(mi)


# ---------------------------------------------------------------- player, rain, ui

func _build_player() -> void:
	player = PlayerScript.new()
	player.name = "Jun"
	player.position = Vector3(-12.0, 0.0, 1.6)
	add_child(player)


func _build_rain() -> void:
	rain = GPUParticles3D.new()
	rain.amount = 1600
	rain.lifetime = 0.7
	rain.visibility_aabb = AABB(Vector3(-20, -14, -20), Vector3(40, 28, 40))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(16, 0.5, 16)
	pm.direction = Vector3(0.12, -1, 0.05)
	pm.initial_velocity_min = 22.0
	pm.initial_velocity_max = 26.0
	pm.gravity = Vector3(0, -8, 0)
	rain.process_material = pm
	var bm := BoxMesh.new()
	bm.size = Vector3(0.012, 0.55, 0.012)
	var rm := StandardMaterial3D.new()
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.albedo_color = Color(0.7, 0.8, 1.0, 0.5)
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.material = rm
	rain.draw_pass_1 = bm
	rain.emitting = false
	add_child(rain)


func _build_post_and_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.material = post_mat
	layer.add_child(rect)

	var ui := CanvasLayer.new()
	ui.layer = 20
	add_child(ui)
	var row := HBoxContainer.new()
	row.position = Vector2(8, 8)
	row.add_theme_constant_override("separation", 6)
	ui.add_child(row)
	for id in LP.NAMES:
		var b := Button.new()
		b.text = LP.P[id]["label"]
		b.add_theme_font_size_override("font_size", 14)
		b.pressed.connect(_apply.bind(id))
		row.add_child(b)
	info = Label.new()
	info.position = Vector2(10, 0)
	info.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	info.position = Vector2(10, -30)
	info.add_theme_font_size_override("font_size", 13)
	info.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
	var st := Reg.status()
	info.text = "ART SLICE  ·  placeholder geometry  ·  real model slots filled %d/%d" % [st["loaded"], st["slots"]]
	ui.add_child(info)
	var touch = TouchScript.new()
	touch.player = player
	ui.add_child(touch)


func _apply(id: String) -> void:
	preset_id = id
	var p: Dictionary = LP.apply(id, env, sun, post_mat)
	AM.apply_wetness(p["wet"])
	for f in facades:
		f.set_shader_parameter("night", p["night"])
		f.set_shader_parameter("wet", p["wet"])
		f.set_shader_parameter("shop_glow", 1.2 * p["signs"])
	for e in sign_mats:
		e[0].set_shader_parameter("emission_strength", e[1] * p["signs"])
	for e in lamps:
		e[0].light_energy = e[1] * p["lamps"]
	for e in reflections:
		e[0].set_shader_parameter("energy", e[1] * 0.6 * (0.2 + p["wet"]) * maxf(p["signs"], p["lamps"]) * (0.4 + 0.6 * p["night"]))
	rain.emitting = p["rain"]


func _process(_d: float) -> void:
	if rain != null and player != null:
		rain.global_position = player.global_position + Vector3(0, 11, 0)
