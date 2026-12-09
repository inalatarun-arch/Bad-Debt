extends RefCounted
## Builds the Shiomi Docks block out of boxes (no imported assets).
## Street runs along X. Buildings and Fumiko's shop on the north side (-Z),
## the fish market east, the quay and sea to the south (+Z).

const Toon = preload("res://scripts/toon.gd")

const SIDEWALK_Y := 0.15


static func _c(hex: String) -> Color:
	return Color(hex)


static func _sign(parent: Node3D, text: String, pos: Vector3, color: Color, px: float = 0.009, size: int = 64) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = px
	l.modulate = color
	l.outline_size = 14
	l.outline_modulate = Color(0.02, 0.02, 0.05)
	l.shaded = false
	l.position = pos
	parent.add_child(l)


static func _lamp(parent: Node3D, x: float, z: float, with_light: bool) -> void:
	Toon.add_cyl(parent, 0.09, 6.0, Vector3(x, SIDEWALK_Y + 3.0, z), Toon.make(_c("#3c424d")), Vector3.ZERO, true)
	Toon.add_box(parent, Vector3(1.0, 0.12, 0.2), Vector3(x + 0.4, SIDEWALK_Y + 6.0, z), Toon.make(_c("#3c424d")))
	Toon.add_box(parent, Vector3(0.5, 0.14, 0.34), Vector3(x + 0.8, SIDEWALK_Y + 5.9, z), Toon.make(_c("#ffd9a0"), 2.0, false, false))
	if with_light:
		var ol := OmniLight3D.new()
		ol.position = Vector3(x + 0.8, SIDEWALK_Y + 5.6, z)
		ol.light_color = Color("#ffc98a")
		ol.light_energy = 2.2
		ol.omni_range = 13.0
		parent.add_child(ol)


static func _windows(parent: Node3D, x0: float, width: float, base_y: float, floors: int, face_z: float, rng: RandomNumberGenerator) -> void:
	var cols := int(width / 1.9)
	for f in range(floors):
		for c in range(cols):
			if rng.randf() < 0.25:
				continue
			var warm: Color = [Color("#ffcf8a"), Color("#ffe1b0"), Color("#9fe8e0"), Color("#ffb38a")][rng.randi() % 4]
			Toon.add_box(parent, Vector3(1.0, 1.1, 0.06), Vector3(x0 + 1.2 + c * 1.9, base_y + 2.2 + f * 2.6, face_z), Toon.make(warm, 1.1, false, false))


## Builds everything under `root`. Returns anchor positions for the player and NPCs.
static func build(root: Node3D, weather: Node) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1995
	var world := Node3D.new()
	world.name = "World"
	root.add_child(world)

	# ---- ground
	Toon.add_box(world, Vector3(100, 0.4, 10), Vector3(0, -0.2, 0), Toon.make(_c("#2a3340"), 0.0, false), true)          # road
	Toon.add_box(world, Vector3(100, 0.3, 4), Vector3(0, 0.0, -7.0), Toon.make(_c("#566170"), 0.0, false), true)          # north sidewalk (top y=.15)
	Toon.add_box(world, Vector3(100, 0.3, 6), Vector3(0, 0.0, 8.0), Toon.make(_c("#5d6672"), 0.0, false), true)           # quay (top y=.15)
	Toon.add_box(world, Vector3(140, 0.2, 80), Vector3(0, -0.5, 50), Toon.make(_c("#1c5a6e"), 0.15, false, false))        # sea
	for i in range(-8, 9):
		Toon.add_box(world, Vector3(1.6, 0.02, 0.14), Vector3(i * 5.5, 0.01, 0.0), Toon.make(_c("#d7d1a8"), 0.1, false, false))
	Toon.add_box(world, Vector3(100, 0.12, 0.2), Vector3(0, 0.02, 4.9), Toon.make(_c("#c9a43a"), 0.0, false))             # yellow edge line
	# invisible walls
	for w in [[Vector3(1, 6, 24), Vector3(-45, 3, 0)], [Vector3(1, 6, 24), Vector3(45, 3, 0)], [Vector3(100, 6, 1), Vector3(0, 3, 11.2)], [Vector3(100, 6, 1), Vector3(0, 3, -9.2)]]:
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = w[0]
		cs.shape = sh
		body.position = w[1]
		body.add_child(cs)
		world.add_child(body)

	# ---- north side buildings (behind the sidewalk)
	Toon.add_box(world, Vector3(10, 6.5, 7), Vector3(-12, 3.25, -12.5), Toon.make(_c("#4a3a35")), true)   # Fumiko's building
	_windows(world, -17.0, 10.0, 2.4, 1, -8.95, rng)
	_fumiko_shop(world, -17.0, 10.0)
	var x := -44.0
	while x < 44.0:
		var bw := 7.0 + rng.randf() * 6.0
		if x + bw > 44.0:
			bw = 44.0 - x
		var in_fumiko := x + bw > -17.4 and x < -6.6
		var in_market := x + bw > 9.5 and x < 18.5
		var h := 5.5 + rng.randf() * 7.0
		var tint: Color = Color("#2b3547").lerp(Color("#3a3452"), rng.randf())
		if not in_fumiko and not in_market:
			Toon.add_box(world, Vector3(bw, h, 7), Vector3(x + bw * 0.5, h * 0.5, -12.5), Toon.make(tint), true)
			_windows(world, x, bw, 0.6, int(h / 2.6), -8.95, rng)
		x += bw + 0.4

	# ---- fish market (Sasaki's stall) at x ~ 14
	_fish_market(world, 14.0)

	# ---- street furniture
	for lx in [-30.0, -18.0, -4.0, 10.0, 24.0, 36.0]:
		_lamp(world, lx, -5.4, lx == -4.0 or lx == 10.0)
	_vending(world, -16.0, -5.6)
	_kei_van(world, -7.5, 2.4)
	_containers(world)
	_crane(world, 36.0, 10.0)

	# ---- puddles (road, sidewalk, quay)
	var py := 0.025
	var pys := SIDEWALK_Y + 0.025
	for p in [
		[Vector3(-4, py, 1.5), 1.5, 0.18], [Vector3(6, py, -2), 1.2, 0.10], [Vector3(-12, py, 2.5), 1.8, 0.30],
		[Vector3(10, py, 3), 1.6, 0.24], [Vector3(18, py, 0), 2.0, 0.38], [Vector3(26, py, 2), 1.4, 0.45],
		[Vector3(-22, py, -1), 1.1, 0.05], [Vector3(0, pys, -6.8), 0.7, 0.08], [Vector3(14, pys, -6.4), 0.9, 0.12],
		[Vector3(-16, pys, -7.2), 0.6, 0.02], [Vector3(30, pys, 8.0), 1.6, 0.28], [Vector3(-2, pys, 7.5), 1.2, 0.15],
		[Vector3(-13.5, pys, -5.2), 0.8, 0.06],
	]:
		weather.add_puddle(p[0], p[1], p[2])

	return {
		"player_start": Vector3(-15.0, SIDEWALK_Y, -5.8),
		"fumiko": Vector3(-11.4, SIDEWALK_Y, -6.0),
		"interest": Vector3(-7.8, SIDEWALK_Y, -6.2),
		"kenta": Vector3(-5.8, 0.0, 1.0),
		"sasaki": Vector3(15.6, SIDEWALK_Y, -6.8),
		"fight_spawns": [Vector3(19.0, 0.0, -1.0), Vector3(20.5, 0.0, 1.5)],
	}


static func _fumiko_shop(world: Node3D, x0: float, w: float) -> void:
	var cx := x0 + w * 0.5
	# awning + door glow + noren
	Toon.add_box(world, Vector3(w - 1.0, 0.25, 2.2), Vector3(cx, 3.4, -7.9), Toon.make(_c("#b3222c")))
	Toon.add_box(world, Vector3(2.2, 2.6, 0.1), Vector3(cx, 1.45, -8.95), Toon.make(_c("#ffd9a0"), 1.6, false, false))
	for i in range(3):
		Toon.add_box(world, Vector3(0.6, 0.9, 0.04), Vector3(cx - 0.75 + i * 0.75, 2.5, -8.85), Toon.make(_c("#14203a")))
	_sign(world, "FUMIKO NOODLES\nふみこ食堂", Vector3(cx, 4.5, -8.9), _c("#ff7f6a"))
	_sign(world, "ROOMS  ¥28,000/MO", Vector3(cx, 5.9, -8.9), _c("#9fd8ff"), 0.006, 48)
	# stools
	for i in range(3):
		Toon.add_cyl(world, 0.22, 0.5, Vector3(cx + 1.8 + i * 0.7, SIDEWALK_Y + 0.25, -6.6), Toon.make(_c("#7a2a2a")))


static func _fish_market(world: Node3D, cx: float) -> void:
	var roof := Toon.make(_c("#2d6f7a"))
	var post := Toon.make(_c("#c7c0ae"))
	for dx in [-4.0, 4.0]:
		for dz in [-8.6, -4.4]:
			Toon.add_cyl(world, 0.12, 3.2, Vector3(cx + dx, SIDEWALK_Y + 1.6, dz), post)
	Toon.add_box(world, Vector3(9.6, 0.25, 4.8), Vector3(cx, SIDEWALK_Y + 3.3, -6.5), roof)
	Toon.add_box(world, Vector3(7.4, 1.0, 1.1), Vector3(cx, SIDEWALK_Y + 0.5, -5.4), Toon.make(_c("#d6d2c4")), true)   # counter
	# lobster tank
	Toon.add_box(world, Vector3(1.8, 0.9, 0.9), Vector3(cx - 2.2, SIDEWALK_Y + 1.45, -5.4), Toon.make(_c("#4fd1c5"), 0.9, false, false))
	for i in range(6):
		Toon.add_box(world, Vector3(0.18, 0.08, 0.3), Vector3(cx - 2.8 + i * 0.22, SIDEWALK_Y + 1.0, -5.4 + (i % 2) * 0.2), Toon.make(_c("#e04a2f")))
	# fish crates
	for i in range(5):
		Toon.add_box(world, Vector3(0.9, 0.5, 0.6), Vector3(cx + 1.0 + i * 0.95, SIDEWALK_Y + 1.25, -5.4), Toon.make(_c("#c9a46a")))
	_sign(world, "SASAKI FISH\n佐々木魚店", Vector3(cx, SIDEWALK_Y + 4.3, -4.5), _c("#ffe066"))
	Toon.add_box(world, Vector3(9.0, 5.0, 0.5), Vector3(cx, 2.5, -9.1), Toon.make(_c("#2a3a44")), true)


static func _vending(world: Node3D, x: float, z: float) -> void:
	Toon.add_box(world, Vector3(1.0, 1.9, 0.8), Vector3(x, SIDEWALK_Y + 0.95, z), Toon.make(_c("#d7e3ea"), 0.0, true, true), true)
	Toon.add_box(world, Vector3(0.8, 1.2, 0.05), Vector3(x, SIDEWALK_Y + 1.2, z + 0.41), Toon.make(_c("#9fe8ff"), 1.2, false, false))


static func _kei_van(world: Node3D, x: float, z: float) -> void:
	var body := Toon.make(_c("#c9d4dc"))
	Toon.add_box(world, Vector3(3.4, 1.5, 1.7), Vector3(x, 1.0, z), body, true)
	Toon.add_box(world, Vector3(1.4, 0.7, 1.6), Vector3(x + 1.3, 1.45, z), Toon.make(_c("#8fb4c8"), 0.3, true, false))
	Toon.add_box(world, Vector3(3.2, 0.12, 0.04), Vector3(x, 1.1, z + 0.86), Toon.make(_c("#2a3a7a")))
	_sign(world, "KUROGANE", Vector3(x - 0.2, 1.4, z + 0.9), _c("#1a1f2b"), 0.005, 48)
	for wx in [-1.0, 1.1]:
		for wz in [-0.85, 0.85]:
			Toon.add_cyl(world, 0.32, 0.22, Vector3(x + wx, 0.34, z + wz), Toon.make(_c("#14131a"), 0.0, false), Vector3(PI * 0.5, 0, 0))


static func _containers(world: Node3D) -> void:
	var cols := ["#2f7f86", "#a5532f", "#b58a2e", "#3d5a8a", "#7a3a3a"]
	var i := 0
	for x in [22.0, 28.5, 35.0]:
		var c := Toon.make(Color(cols[i % 5]))
		Toon.add_box(world, Vector3(6.0, 2.6, 2.4), Vector3(x, SIDEWALK_Y + 1.3, 8.6), c, true)
		i += 1
	Toon.add_box(world, Vector3(6.0, 2.6, 2.4), Vector3(25.0, SIDEWALK_Y + 3.9, 8.6), Toon.make(Color(cols[3])), true)
	Toon.add_box(world, Vector3(6.0, 2.6, 2.4), Vector3(-30.0, SIDEWALK_Y + 1.3, 8.4), Toon.make(Color(cols[2])), true)
	Toon.add_box(world, Vector3(6.0, 2.6, 2.4), Vector3(-23.0, SIDEWALK_Y + 1.3, 8.4), Toon.make(Color(cols[1])), true)


static func _crane(world: Node3D, x: float, z: float) -> void:
	var m := Toon.make(Color("#c4572c"))
	for dx in [-3.0, 3.0]:
		for dz in [-2.0, 2.0]:
			Toon.add_box(world, Vector3(0.4, 14.0, 0.4), Vector3(x + dx, 7.0, z + dz), m)
	Toon.add_box(world, Vector3(7.0, 0.6, 5.0), Vector3(x, 14.0, z), m)
	Toon.add_box(world, Vector3(0.5, 0.5, 18.0), Vector3(x, 14.6, z + 6.0), m)
	Toon.add_box(world, Vector3(0.3, 0.3, 0.3), Vector3(x, 14.8, z + 15.2), Toon.make(Color("#ff3030"), 2.0, false, false))
