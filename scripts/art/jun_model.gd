extends RefCounted
## Loads Jun's test model (assets/raw/jun_okabe/jun_okabe_character.glb) and turns it into the
## same rig dictionary Humanoid.build() returns, so player.gd can animate it the same way.
##
## The GLB is a rigid-part model (78 named meshes, no skeleton), built Z-up and facing -Y.
## Here it is turned Y-up and facing -Z, its parts are grouped under limb pivots, and every
## surface gets the project's three-band toon material with an ink outline (next_pass).
## Returns {} if the file is missing, so callers fall back to the box person.

const AM = preload("res://scripts/art/anime_materials.gd")
const PATH := "res://assets/raw/jun_okabe/jun_okabe_character.glb"

# Pivot positions in Godot space (metres, feet at y = 0).
const HIP := Vector3(0.10, 0.95, 0.0)
const SHOULDER := Vector3(0.29, 1.47, 0.0)
const NECK := Vector3(0.0, 1.50, 0.0)

const SKIN := ["head", "jaw", "ear", "neck", "nose", "hand", "finger", "thumb"]
const HAIR := ["hair", "fringe", "eyebrow"]
const METAL := ["watch", "glasses", "latch"]
const INK := ["eye", "mouth"]


static func build() -> Dictionary:
	if not ResourceLoader.exists(PATH):
		return {}
	var scene: PackedScene = load(PATH)
	var src: Node3D = scene.instantiate()

	var root := Node3D.new()
	root.name = "JunModel"
	var body := Node3D.new()
	body.name = "Body"
	root.add_child(body)
	var piv := {}
	for id in ["leg_l", "leg_r", "arm_l", "arm_r", "head"]:
		var p := Node3D.new()
		p.name = id
		body.add_child(p)
		piv[id] = p
	piv["leg_l"].position = Vector3(-HIP.x, HIP.y, 0)
	piv["leg_r"].position = Vector3(HIP.x, HIP.y, 0)
	piv["arm_l"].position = Vector3(-SHOULDER.x, SHOULDER.y, 0)
	piv["arm_r"].position = Vector3(SHOULDER.x, SHOULDER.y, 0)
	piv["head"].position = NECK

	# Z-up / facing -Y  ->  Y-up / facing -Z:  (x, y, z) -> (-x, z, y)
	var fix := Basis(Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0))
	var props := {}
	for mi in _meshes(src):
		var n := String(mi.name)
		var xf: Transform3D = mi.global_transform if mi.is_inside_tree() else _accum(mi)
		xf = Transform3D(fix, Vector3.ZERO) * xf
		var centre: Vector3 = xf * mi.mesh.get_aabb().get_center()
		var target: Node3D = body
		var group := _group(n)
		if group == "leg" or group == "arm":
			target = piv[group + ("_l" if centre.x < 0.0 else "_r")]
		elif group == "head":
			target = piv["head"]
		if n.contains("trouser_shin"):
			xf = _stretch_shin(xf, mi.mesh.get_aabb())
		var copy := MeshInstance3D.new()
		copy.name = n
		var flat: bool = mi.mesh.surface_get_array_len(0) <= 5
		copy.mesh = _double_sided(mi.mesh) if flat else mi.mesh
		copy.transform = target.transform.affine_inverse() * xf
		_restyle(copy, n, flat)
		target.add_child(copy)
		if n.begins_with("umbrella") or n.begins_with("briefcase"):
			props[n] = copy

	src.free()
	return {"root": root, "body": body, "head": piv["head"], "arm_l": piv["arm_l"], "arm_r": piv["arm_r"],
		"leg_l": piv["leg_l"], "leg_r": piv["leg_r"], "props": props, "model": true}


static func _group(n: String) -> String:
	for k in ["shoe", "trouser", "cuff"]:
		if n.contains(k) and not n.contains("shirt_cuff"):
			return "leg"
	for k in ["shoulder", "sleeve", "elbow", "shirt_cuff", "hand", "finger", "thumb", "watch"]:
		if n.contains(k):
			return "arm"
	for k in ["head", "jaw", "ear", "hair", "fringe", "glasses", "eye", "nose", "mouth"]:
		if n.contains(k):
			return "head"
	return "body"


static func _kind(n: String) -> String:
	for k in INK:
		if n.begins_with(k) and not n.begins_with("eyebrow"):
			return "ink"
	for k in HAIR:
		if n.contains(k):
			return "hair"
	for k in SKIN:
		if n.contains(k):
			return "skin"
	for k in METAL:
		if n.contains(k):
			return "metal"
	return "cloth"


## The model's trouser shin stops 24 cm above the turn-up (0.45 m vs 0.21 m), which leaves a
## gap above each shoe. Stretch the shin down to the turn-up so the legs read as whole.
static func _stretch_shin(xf: Transform3D, aabb: AABB) -> Transform3D:
	var top := (xf * (aabb.position + aabb.size)).y
	var bottom := (xf * aabb.position).y
	var lo := minf(top, bottom)
	var hi := maxf(top, bottom)
	var k := (hi - 0.19) / (hi - lo)
	var squash := Transform3D(Basis.from_scale(Vector3(1, k, 1)), Vector3(0, hi - hi * k, 0))
	return squash * xf


## Lapels, collar and tie are single quads (4-5 vertices), some wound the wrong way, so they show their back
## (or the ink hull) from the front. Add a reversed copy of each triangle so both sides draw.
static func _double_sided(mesh: Mesh) -> Mesh:
	var out := ArrayMesh.new()
	for s in mesh.get_surface_count():
		var arr: Array = mesh.surface_get_arrays(s)
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		if idx.is_empty():
			for i in arr[Mesh.ARRAY_VERTEX].size():
				idx.append(i)
		var both := PackedInt32Array(idx)
		for t in range(0, idx.size(), 3):
			both.append_array([idx[t], idx[t + 2], idx[t + 1]])
		arr[Mesh.ARRAY_INDEX] = both
		arr[Mesh.ARRAY_NORMAL] = null
		var st := SurfaceTool.new()
		st.create_from_arrays(arr)
		st.deindex()
		st.generate_normals()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays())
		out.surface_set_material(s, mesh.surface_get_material(s))
	return out


static func _restyle(mi: MeshInstance3D, n: String, flat: bool = false) -> void:
	var kind := _kind(n)
	for s in mi.mesh.get_surface_count():
		var col := Color(0.5, 0.5, 0.5)
		var src_mat := mi.mesh.surface_get_material(s)
		if src_mat is BaseMaterial3D:
			col = (src_mat as BaseMaterial3D).albedo_color
		var m: ShaderMaterial
		if kind == "ink" or flat:
			m = AM.toon(col, 0.0, not flat, "default" if kind == "ink" else kind)
		else:
			# Thin lines on small parts (fingers, glasses, eyes) so they do not turn into blobs.
			var small := mi.mesh.get_aabb().size.length() < 0.12
			m = AM.toon(col, 0.0, true, kind)
			m.next_pass = AM.outline(0.9 if small else 1.4, 1.0, false)
		mi.set_surface_override_material(s, m)


static func _meshes(n: Node) -> Array:
	var out := []
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		out.append(n)
	for c in n.get_children():
		out.append_array(_meshes(c))
	return out


static func _accum(n: Node) -> Transform3D:
	var t := Transform3D.IDENTITY
	var cur: Node = n
	while cur != null and cur is Node3D:
		t = (cur as Node3D).transform * t
		cur = cur.get_parent()
	return t
