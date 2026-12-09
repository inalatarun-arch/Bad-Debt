extends RefCounted
## Factory for the anime look: cel-shaded surfaces, ink outlines, painted facades, glow.

const TOON_SHADER := preload("res://shaders/anime/anime_toon.gdshader")
const OUTLINE_SHADER := preload("res://shaders/anime/anime_outline.gdshader")
const FACADE_SHADER := preload("res://shaders/anime/anime_facade.gdshader")
const REFLECT_SHADER := preload("res://shaders/anime/anime_reflection.gdshader")

static var _outline_cache := {}
static var _wet_mats: Array = []   # ShaderMaterials that react to rain/dry


## Shadow hue per surface kind. Skin keeps warm shadows, metal and glass cooler and tighter.
const KINDS := {
	"default": {"shadow": Color("#6a75b8"), "mid": Color("#c2c9f0")},
	"skin": {"shadow": Color("#c98a86"), "mid": Color("#f2cdb8"), "soft": 0.05},
	"hair": {"shadow": Color("#4a4f86"), "mid": Color("#9aa3d6"), "spec": 0.7},
	"cloth": {"shadow": Color("#5c6199"), "mid": Color("#b4badf")},
	"metal": {"shadow": Color("#505a80"), "mid": Color("#aab6d4"), "spec": 0.9, "size": 0.8},
	"glass": {"shadow": Color("#33406a"), "mid": Color("#8ea4d6"), "spec": 1.0, "size": 0.9},
	"concrete": {"shadow": Color("#585f84"), "mid": Color("#aab0c8")},
	"asphalt": {"shadow": Color("#3a4268"), "mid": Color("#8890b0"), "spec": 0.35, "size": 0.3},
}


static func toon(color: Color, emission: float = 0.0, wettable: bool = true, kind: String = "default") -> ShaderMaterial:
	var k: Dictionary = KINDS.get(kind, KINDS["default"])
	var m := ShaderMaterial.new()
	m.shader = TOON_SHADER
	m.set_shader_parameter("albedo", color)
	m.set_shader_parameter("shadow_tint", k["shadow"])
	m.set_shader_parameter("mid_tint", k["mid"])
	m.set_shader_parameter("band_soft", k.get("soft", 0.02))
	m.set_shader_parameter("spec_strength", k.get("spec", 0.0))
	m.set_shader_parameter("spec_size", k.get("size", 0.5))
	m.set_shader_parameter("emission_strength", emission)
	if kind == "skin" or kind == "hair" or kind == "cloth":
		m.set_shader_parameter("rim_strength", 0.35)
		m.set_shader_parameter("rim_width", 0.28)
	if wettable and emission <= 0.0:
		_wet_mats.append(m)
	return m


static func outline(thickness_px: float = 1.6, importance: float = 1.0, radial: bool = true) -> ShaderMaterial:
	var key := "%s|%s|%s" % [thickness_px, importance, radial]
	if _outline_cache.has(key):
		return _outline_cache[key]
	var m := ShaderMaterial.new()
	m.shader = OUTLINE_SHADER
	m.set_shader_parameter("thickness_px", thickness_px)
	m.set_shader_parameter("importance", importance)
	m.set_shader_parameter("radial_normals", radial)
	_outline_cache[key] = m
	return m


static func inked(color: Color, kind: String = "default", emission: float = 0.0, thickness_px: float = 1.6, importance: float = 1.0, radial: bool = true) -> ShaderMaterial:
	var m := toon(color, emission, true, kind)
	m.next_pass = outline(thickness_px, importance, radial)
	return m


static func facade(wall: Color, height: float, seed_val: float, shop_color: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = FACADE_SHADER
	m.set_shader_parameter("wall", wall)
	m.set_shader_parameter("height", height)
	m.set_shader_parameter("seed", seed_val)
	m.set_shader_parameter("shop_color", shop_color)
	return m


static func reflection(tint: Color, energy: float = 1.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = REFLECT_SHADER
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("energy", energy)
	return m


static func apply_wetness(w: float) -> void:
	for m in _wet_mats:
		m.set_shader_parameter("wet", w)
