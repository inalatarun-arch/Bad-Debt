extends Node3D
## Weather + wetness model.
## Rain soaks every toon material and fills the puddles. Sun dries the ground first
## and the puddles last, slowly enough to watch. Use set_weather("rain" | "dusk" | "sun").

const Toon = preload("res://scripts/toon.gd")
const PUDDLE_SHADER = preload("res://shaders/puddle.gdshader")

var follow: Node3D = null          # rain emitter follows this node
var wet := 1.0                     # 0..1 surface wetness
var puddle_level := 1.0            # 0..1 how full the puddles are
var state_name := "rain"

var _states := {}
var _cur := {}
var _tgt := {}
var _env: Environment
var _sky: ProceduralSkyMaterial
var _sun: DirectionalLight3D
var _rain: GPUParticles3D
var _puddles: Array = []
var _last_wet := -1.0


func _ready() -> void:
	_states = _make_states()
	_cur = _states["rain"].duplicate()
	_tgt = _states["rain"]
	_build_environment()
	_build_rain()
	_apply()
	Toon.apply_wetness(wet)


func _make_states() -> Dictionary:
	return {
		"rain": {
			"sky_top": Color("#16384f"), "sky_hor": Color("#3f7388"), "ground": Color("#0b1b26"),
			"sun_energy": 0.35, "sun_color": Color("#9fc7ff"),
			"ambient": Color("#4b6a80"), "ambient_energy": 1.0,
			"fog": Color("#2c5566"), "fog_density": 0.010, "rain": 1.0, "dry": 0.0,
		},
		"dusk": {
			"sky_top": Color("#3a2a52"), "sky_hor": Color("#e2693a"), "ground": Color("#25100b"),
			"sun_energy": 1.1, "sun_color": Color("#ff8a3d"),
			"ambient": Color("#8c6a6a"), "ambient_energy": 1.0,
			"fog": Color("#c4683f"), "fog_density": 0.006, "rain": 0.0, "dry": 0.4,
		},
		"sun": {
			"sky_top": Color("#4e9bd0"), "sky_hor": Color("#d9ecef"), "ground": Color("#8aa0a6"),
			"sun_energy": 1.7, "sun_color": Color("#fff1cf"),
			"ambient": Color("#a8bcc8"), "ambient_energy": 1.1,
			"fog": Color("#bcd5d8"), "fog_density": 0.003, "rain": 0.0, "dry": 1.0,
		},
	}


func _build_environment() -> void:
	_env = Environment.new()
	_env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	_sky = ProceduralSkyMaterial.new()
	sky.sky_material = _sky
	_env.sky = sky
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_env.glow_enabled = true
	_env.glow_intensity = 0.8
	_env.fog_enabled = true
	var we := WorldEnvironment.new()
	we.environment = _env
	add_child(we)

	_sun = DirectionalLight3D.new()
	_sun.rotation_degrees = Vector3(-48.0, 32.0, 0.0)
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 70.0
	add_child(_sun)


func _build_rain() -> void:
	_rain = GPUParticles3D.new()
	_rain.amount = 3000
	_rain.lifetime = 0.9
	_rain.visibility_aabb = AABB(Vector3(-22, -16, -22), Vector3(44, 32, 44))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(15, 0.5, 15)
	pm.direction = Vector3(0.12, -1.0, 0.0)
	pm.spread = 2.0
	pm.initial_velocity_min = 22.0
	pm.initial_velocity_max = 26.0
	pm.gravity = Vector3(0, -10, 0)
	pm.particle_flag_align_y = true
	_rain.process_material = pm
	var streak := BoxMesh.new()
	streak.size = Vector3(0.012, 0.6, 0.012)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.75, 0.88, 1.0, 0.5)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	streak.material = mat
	_rain.draw_pass_1 = streak
	add_child(_rain)


func set_weather(weather_name: String) -> void:
	if _states.has(weather_name):
		state_name = weather_name
		_tgt = _states[weather_name]


## Adds a puddle that fills with rain and shrinks away as the ground dries.
## threshold: puddle level below which this one is gone (small ones vanish first).
func add_puddle(pos: Vector3, radius: float, threshold: float) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.0
	cm.bottom_radius = 1.0
	cm.height = 0.02
	cm.radial_segments = 16
	cm.rings = 1
	mi.mesh = cm
	var mat := ShaderMaterial.new()
	mat.shader = PUDDLE_SHADER
	mat.set_shader_parameter("phase", randf() * 6.28)
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_puddles.append({
		"node": mi, "mat": mat, "r": radius, "th": threshold,
		"rx": 1.15 + randf() * 0.3, "rz": 0.85 + randf() * 0.2,
	})


func _process(delta: float) -> void:
	var k := 1.0 - exp(-delta * 1.6)
	for key in _tgt.keys():
		_cur[key] = lerp(_cur[key], _tgt[key], k)

	var raining: bool = float(_tgt["rain"]) > 0.5
	if raining:
		wet = minf(1.0, wet + delta * 0.15)
		puddle_level = minf(1.0, puddle_level + delta * 0.05)
	else:
		var dry: float = float(_tgt["dry"])
		var ts: float = GameState.time_scale_debug
		wet = maxf(0.0, wet - delta * 0.022 * dry * ts)
		puddle_level = maxf(0.0, puddle_level - delta * 0.010 * dry * ts)

	_apply()
	if absf(wet - _last_wet) > 0.01:
		_last_wet = wet
		Toon.apply_wetness(wet)
	_update_puddles()
	if follow != null:
		_rain.global_position = follow.global_position + Vector3(0, 11, 0)


func _apply() -> void:
	_sky.sky_top_color = _cur["sky_top"]
	_sky.sky_horizon_color = _cur["sky_hor"]
	_sky.ground_horizon_color = _cur["sky_hor"]
	_sky.ground_bottom_color = _cur["ground"]
	_sun.light_energy = float(_cur["sun_energy"])
	_sun.light_color = _cur["sun_color"]
	_env.ambient_light_color = _cur["ambient"]
	_env.ambient_light_energy = float(_cur["ambient_energy"])
	_env.fog_light_color = _cur["fog"]
	_env.fog_density = float(_cur["fog_density"])
	var r: float = float(_cur["rain"])
	_rain.emitting = r > 0.03
	_rain.amount_ratio = clampf(r, 0.02, 1.0)


func _update_puddles() -> void:
	var tint: Color = _cur["sky_hor"]
	var raining: float = 1.0 if float(_cur["rain"]) > 0.5 else 0.0
	for p in _puddles:
		var sz: float = clampf((puddle_level - float(p["th"])) / 0.4, 0.0, 1.0)
		var e: float = sz * sz * (3.0 - 2.0 * sz)
		var node: MeshInstance3D = p["node"]
		node.visible = sz > 0.02
		if not node.visible:
			continue
		var kk: float = 0.25 + 0.75 * e
		var r: float = float(p["r"])
		node.scale = Vector3(r * float(p["rx"]) * kk, 1.0, r * float(p["rz"]) * kk)
		var mat: ShaderMaterial = p["mat"]
		mat.set_shader_parameter("amount", minf(1.0, e * 3.0))
		mat.set_shader_parameter("tint", tint)
		mat.set_shader_parameter("rain", raining)
