shader_type spatial;
render_mode cull_back;
// Three-band cel shader. Shadow colour comes from shadow_tint (directional light) so
// each material can choose its own shadow hue. Rim and hard specular are optional.

uniform vec4 albedo : source_color = vec4(1.0);
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform bool use_tex = false;
uniform vec3 shadow_tint : source_color = vec3(0.42, 0.46, 0.72);
uniform vec3 mid_tint : source_color = vec3(0.76, 0.79, 0.96);
uniform float band_a = 0.16;
uniform float band_b = 0.55;
uniform float band_soft = 0.02;
uniform float spec_strength = 0.0;
uniform float spec_size = 0.5;
uniform vec3 rim_color : source_color = vec3(0.45, 0.65, 1.0);
uniform float rim_strength = 0.0;
uniform float rim_width = 0.3;
uniform float emission_strength = 0.0;
uniform float wet : hint_range(0.0, 1.0) = 0.0;
uniform float light_gain = 1.0;

void fragment() {
	vec4 c = albedo;
	if (use_tex) {
		c *= texture(albedo_tex, UV);
	}
	ALBEDO = c.rgb * (1.0 - 0.38 * wet);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	float edge = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = smoothstep(1.0 - rim_width, 1.0 - rim_width + 0.05, edge);
	EMISSION = c.rgb * emission_strength + rim_color * rim * rim_strength;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float t = ndl * ATTENUATION;
	float b1 = smoothstep(band_a - band_soft, band_a + band_soft, t);
	float b2 = smoothstep(band_b - band_soft, band_b + band_soft, t);
	if (LIGHT_IS_DIRECTIONAL) {
		vec3 tone = mix(shadow_tint, mix(mid_tint, vec3(1.0), b2), b1);
		DIFFUSE_LIGHT += tone * LIGHT_COLOR * light_gain;
	} else {
		DIFFUSE_LIGHT += LIGHT_COLOR * (b1 + b2) * 0.5 * light_gain;
	}
	vec3 h = normalize(LIGHT + VIEW);
	float s = pow(max(dot(NORMAL, h), 0.0), mix(12.0, 300.0, spec_size));
	float sp = step(0.5, s * clamp(ATTENUATION, 0.0, 1.0)) * (spec_strength + wet * 0.6);
	SPECULAR_LIGHT += LIGHT_COLOR * sp;
}
