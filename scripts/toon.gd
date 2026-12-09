extends RefCounted
## Cel-shaded material factory + wetness registry + small mesh helpers.
## Every material made here darkens and gets shinier when apply_wetness() is called.

const AM = preload("res://scripts/art/anime_materials.gd")
static var use_anime := true      # true = three-band shader with screen-space ink outlines
static var _cache := {}
static var _wet_list: Array = []   # entries: [material, base_color]
static var _outline: StandardMaterial3D = null


static func _outline_mat() -> StandardMaterial3D:
	if _outline == null:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color("#0b0d14")
		m.cull_mode = BaseMaterial3D.CULL_FRONT
		m.grow = true
		m.grow_amount = 0.022
		_outline = m
	return _outline


static func make(color: Color, emission: float = 0.0, outline: bool = true, wettable: bool = true, kind: String = "default") -> Material:
	var key := "%s|%s|%s|%s|%s" % [color.to_html(), emission, outline, wettable, kind]
	if _cache.has(key):
		return _cache[key]
	if use_anime:
		var am: ShaderMaterial = AM.toon(color, emission, wettable, kind)
		if outline:
			am.next_pass = AM.outline(1.5, 1.0, true)
		_cache[key] = am
		return am
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_TOON
	m.roughness = 0.85
	m.metallic_specular = 0.3
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emission
	if outline:
		m.next_pass = _outline_mat()
	if wettable and emission <= 0.0:
		_wet_list.append([m, color])
	_cache[key] = m
	return m


static func apply_wetness(w: float) -> void:
	AM.apply_wetness(w)
	for e in _wet_list:
		var m: StandardMaterial3D = e[0]
		var base: Color = e[1]
		m.albedo_color = base.darkened(0.38 * w)
		m.roughness = lerpf(0.85, 0.22, w)
		m.metallic_specular = lerpf(0.3, 0.9, w)


static func add_box(parent: Node, size: Vector3, pos: Vector3, mat: Material, collide: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = mat
	mi.mesh = bm
	mi.position = pos
	parent.add_child(mi)
	if collide:
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		cs.shape = shape
		body.add_child(cs)
		mi.add_child(body)
	return mi


static func add_cyl(parent: Node, radius: float, height: float, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO, collide: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = height
	cm.radial_segments = 10
	cm.rings = 1
	cm.material = mat
	mi.mesh = cm
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	if collide:
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = radius
		shape.height = height
		cs.shape = shape
		body.add_child(cs)
		mi.add_child(body)
	return mi
