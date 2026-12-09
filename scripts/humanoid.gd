extends RefCounted
## Builds a low-poly box person. Front of the model faces -Z (Godot forward).
## Returns {root, head, arm_l, arm_r, leg_l, leg_r} so callers can animate the pivots.

const Toon = preload("res://scripts/toon.gd")


static func _limb(parent: Node3D, pivot_pos: Vector3, size: Vector3, mat: Material) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = pivot_pos
	parent.add_child(pivot)
	Toon.add_box(pivot, size, Vector3(0, -size.y * 0.5, 0), mat)
	return pivot


static func build(o: Dictionary) -> Dictionary:
	var skin: Color = o.get("skin", Color("#d9a888"))
	var cloth: Color = o.get("cloth", Color("#76729a"))
	var pants: Color = o.get("pants", cloth.darkened(0.15))
	var hair: Color = o.get("hair", Color("#16131c"))
	var m_skin := Toon.make(skin, 0.0, true, true, "skin")
	var m_cloth := Toon.make(cloth, 0.0, true, true, "cloth")
	var m_pants := Toon.make(pants)
	var m_hair := Toon.make(hair, 0.0, true, true, "hair")
	var m_dark := Toon.make(Color("#15131a"), 0.0, false)

	var root := Node3D.new()
	var body := Node3D.new()
	body.scale = Vector3.ONE * float(o.get("height", 0.9))
	root.add_child(body)

	var leg_l := _limb(body, Vector3(-0.14, 0.84, 0), Vector3(0.22, 0.84, 0.26), m_pants)
	var leg_r := _limb(body, Vector3(0.14, 0.84, 0), Vector3(0.22, 0.84, 0.26), m_pants)
	Toon.add_box(leg_l, Vector3(0.24, 0.12, 0.34), Vector3(0, -0.84, -0.04), Toon.make(Color("#1a1820")))
	Toon.add_box(leg_r, Vector3(0.24, 0.12, 0.34), Vector3(0, -0.84, -0.04), Toon.make(Color("#1a1820")))

	Toon.add_box(body, Vector3(0.64, 0.74, 0.38), Vector3(0, 1.2, 0), m_cloth)
	if o.get("apron", false):
		Toon.add_box(body, Vector3(0.66, 0.52, 0.02), Vector3(0, 1.08, -0.2), Toon.make(Color("#efe9dc")))
	if o.get("tie", false):
		Toon.add_box(body, Vector3(0.09, 0.42, 0.02), Vector3(0, 1.22, -0.2), Toon.make(Color("#a3202c")))
		Toon.add_box(body, Vector3(0.2, 0.08, 0.02), Vector3(0, 1.5, -0.2), Toon.make(Color("#ece9f2")))

	var arm_l := _limb(body, Vector3(-0.41, 1.54, 0), Vector3(0.18, 0.66, 0.2), m_cloth)
	var arm_r := _limb(body, Vector3(0.41, 1.54, 0), Vector3(0.18, 0.66, 0.2), m_cloth)
	Toon.add_box(arm_l, Vector3(0.16, 0.16, 0.18), Vector3(0, -0.72, 0), m_skin)
	Toon.add_box(arm_r, Vector3(0.16, 0.16, 0.18), Vector3(0, -0.72, 0), m_skin)

	var head := Node3D.new()
	head.position = Vector3(0, 1.78, 0)
	body.add_child(head)
	Toon.add_box(head, Vector3(0.38, 0.4, 0.38), Vector3.ZERO, m_skin)
	if o.get("bald", false):
		pass
	else:
		Toon.add_box(head, Vector3(0.42, 0.14, 0.42), Vector3(0, 0.2, 0.0), m_hair)
		Toon.add_box(head, Vector3(0.42, 0.34, 0.08), Vector3(0, 0.02, 0.16), m_hair)
		Toon.add_box(head, Vector3(0.4, 0.12, 0.06), Vector3(0, 0.12, -0.19), m_hair)
	for sx in [-1.0, 1.0]:
		Toon.add_box(head, Vector3(0.06, 0.07, 0.02), Vector3(sx * 0.09, 0.0, -0.195), m_dark)
	Toon.add_box(head, Vector3(0.12, 0.02, 0.02), Vector3(0, -0.12, -0.195), m_dark)
	if o.get("glasses", false):
		var m_glass := Toon.make(Color("#cfd8e6"), 0.6, false)
		for sx in [-1.0, 1.0]:
			Toon.add_box(head, Vector3(0.14, 0.11, 0.02), Vector3(sx * 0.09, 0.0, -0.2), m_glass)
		Toon.add_box(head, Vector3(0.05, 0.02, 0.02), Vector3(0, 0.02, -0.2), m_glass)
	if o.has("cap"):
		Toon.add_box(head, Vector3(0.44, 0.1, 0.44), Vector3(0, 0.24, 0), Toon.make(o["cap"]))
		Toon.add_box(head, Vector3(0.36, 0.04, 0.2), Vector3(0, 0.2, -0.3), Toon.make(o["cap"]))

	return {"root": root, "head": head, "arm_l": arm_l, "arm_r": arm_r, "leg_l": leg_l, "leg_r": leg_r, "body": body}
