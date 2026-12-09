extends RefCounted
## Five reusable lighting looks. apply() pushes one onto an Environment, the sun, the
## post-process material and a dictionary of scene knobs the caller reads (wet, night, signs, lamps).

const NAMES := ["deep_blue_night", "orange_sunset", "neon_district", "rainy_night", "coastal_highway"]

const P := {
	"deep_blue_night": {
		"label": "Deep blue night",
		"sky_top": Color("#040a1c"), "sky_horizon": Color("#17305a"), "sky_ground": Color("#050810"),
		"ambient": Color("#33568a"), "ambient_energy": 0.5,
		"fog": Color("#0b1a33"), "fog_density": 0.010,
		"sun_color": Color("#7d9be0"), "sun_energy": 0.4, "sun_rot": Vector3(-48, 35, 0),
		"glow": 0.55, "glow_threshold": 0.85,
		"post": {"saturation": 1.06, "contrast": 1.08, "lift": Color("#02060f"), "gain": Color("#f3f7ff"), "grain": 0.03, "vignette": 0.30},
		"wet": 0.35, "night": 1.0, "signs": 1.0, "lamps": 1.0, "rain": false},
	"orange_sunset": {
		"label": "Orange sunset",
		"sky_top": Color("#4a4a8a"), "sky_horizon": Color("#ff8f45"), "sky_ground": Color("#3a2230"),
		"ambient": Color("#c27a68"), "ambient_energy": 0.6,
		"fog": Color("#e5905a"), "fog_density": 0.009,
		"sun_color": Color("#ffa54d"), "sun_energy": 1.7, "sun_rot": Vector3(-10, -72, 0),
		"glow": 0.7, "glow_threshold": 0.9,
		"post": {"saturation": 1.1, "contrast": 1.07, "lift": Color("#150808"), "gain": Color("#fff1e0"), "grain": 0.028, "vignette": 0.32},
		"wet": 0.0, "night": 0.1, "signs": 0.4, "lamps": 0.2, "rain": false},
	"neon_district": {
		"label": "Neon district",
		"sky_top": Color("#05051a"), "sky_horizon": Color("#2a1550"), "sky_ground": Color("#04040a"),
		"ambient": Color("#3a2e72"), "ambient_energy": 0.45,
		"fog": Color("#160b30"), "fog_density": 0.016,
		"sun_color": Color("#6a6ac0"), "sun_energy": 0.3, "sun_rot": Vector3(-55, 20, 0),
		"glow": 0.95, "glow_threshold": 0.8,
		"post": {"saturation": 1.12, "contrast": 1.1, "lift": Color("#05030f"), "gain": Color("#fff2f8"), "grain": 0.034, "vignette": 0.34},
		"wet": 0.85, "night": 1.0, "signs": 2.3, "lamps": 0.7, "rain": false},
	"rainy_night": {
		"label": "Rainy night",
		"sky_top": Color("#0a1118"), "sky_horizon": Color("#1f2d3a"), "sky_ground": Color("#06090d"),
		"ambient": Color("#3b5068"), "ambient_energy": 0.5,
		"fog": Color("#15222e"), "fog_density": 0.026,
		"sun_color": Color("#8aa0b8"), "sun_energy": 0.3, "sun_rot": Vector3(-60, 30, 0),
		"glow": 0.7, "glow_threshold": 0.8,
		"post": {"saturation": 0.96, "contrast": 1.08, "lift": Color("#04080e"), "gain": Color("#e8f0f8"), "grain": 0.04, "vignette": 0.36},
		"wet": 1.0, "night": 1.0, "signs": 1.3, "lamps": 1.2, "rain": true},
	"coastal_highway": {
		"label": "Coastal highway",
		"sky_top": Color("#02050f"), "sky_horizon": Color("#123057"), "sky_ground": Color("#040810"),
		"ambient": Color("#2a4c80"), "ambient_energy": 0.5,
		"fog": Color("#0a2040"), "fog_density": 0.007,
		"sun_color": Color("#6a8ccc"), "sun_energy": 0.4, "sun_rot": Vector3(-35, 60, 0),
		"glow": 0.6, "glow_threshold": 0.85,
		"post": {"saturation": 1.05, "contrast": 1.07, "lift": Color("#02060f"), "gain": Color("#f0f6ff"), "grain": 0.03, "vignette": 0.30},
		"wet": 0.4, "night": 0.3, "signs": 0.6, "lamps": 1.4, "rain": false},
}


static func apply(preset_id: String, env: Environment, sun: DirectionalLight3D, post: ShaderMaterial) -> Dictionary:
	var p: Dictionary = P[preset_id]
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = p["sky_top"]
	sky.sky_horizon_color = p["sky_horizon"]
	sky.ground_horizon_color = p["sky_horizon"].darkened(0.4)
	sky.ground_bottom_color = p["sky_ground"]
	sky.sun_angle_max = 6.0
	var s := Sky.new()
	s.sky_material = sky
	env.background_mode = Environment.BG_SKY
	env.sky = s
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = p["ambient"]
	env.ambient_light_energy = p["ambient_energy"]
	env.fog_enabled = true
	env.fog_light_color = p["fog"]
	env.fog_density = p["fog_density"]
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = p["glow"]
	env.glow_hdr_threshold = p["glow_threshold"]
	env.glow_bloom = 0.1
	sun.light_color = p["sun_color"]
	sun.light_energy = p["sun_energy"]
	sun.rotation_degrees = p["sun_rot"]
	sun.shadow_enabled = true
	if post != null:
		var q: Dictionary = p["post"]
		for k in q:
			post.set_shader_parameter(k, q[k])
	return p
