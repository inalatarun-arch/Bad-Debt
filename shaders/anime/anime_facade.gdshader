shader_type spatial;
render_mode cull_back;
// Painted-looking building facade for BoxMesh buildings (prototype stand-in until the
// detailed hero models are imported). Windows, balcony lines, grime and a lit shop band.

uniform vec3 wall : source_color = vec3(0.55, 0.56, 0.60);
uniform vec3 glass : source_color = vec3(0.04, 0.06, 0.13);
uniform vec3 lit_a : source_color = vec3(1.0, 0.76, 0.40);
uniform vec3 lit_b : source_color = vec3(0.72, 0.92, 1.0);
uniform vec3 shop_color : source_color = vec3(1.0, 0.30, 0.50);
uniform vec2 cell = vec2(3.0, 3.2);
uniform vec2 win = vec2(0.58, 0.50);
uniform float lit_ratio = 0.32;
uniform float seed = 1.0;
uniform float height = 20.0;
uniform float shop_h = 3.6;
uniform float shop_glow = 0.0;
uniform float night = 1.0;
uniform vec3 shadow_tint : source_color = vec3(0.40, 0.44, 0.70);
uniform vec3 mid_tint : source_color = vec3(0.76, 0.79, 0.96);
uniform float wet : hint_range(0.0, 1.0) = 0.0;
uniform float light_gain = 1.0;

varying vec3 vpos;
varying vec3 vnorm;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	vpos = VERTEX;
	vnorm = NORMAL;
}

void fragment() {
	bool side = abs(vnorm.y) < 0.5;
	vec3 col = wall;
	vec3 emis = vec3(0.0);
	float yy = vpos.y + height * 0.5;
	if (side) {
		float face = abs(vnorm.x) > 0.5 ? 17.0 : 0.0;
		vec2 q = vec2(abs(vnorm.x) > 0.5 ? vpos.z : vpos.x, yy);
		vec2 id = floor(q / cell);
		vec2 f = fract(q / cell);
		float h1 = hash(id + seed + face);
		float h2 = hash(id * 1.7 + seed * 3.1 + face);
		col *= 0.92 + 0.16 * h1;
		col *= 1.0 - 0.07 * hash(vec2(floor(q.x * 5.0), seed));
		col *= mix(0.72, 1.0, smoothstep(0.0, 7.0, yy));
		if (yy < shop_h) {
			float band = step(0.2, f.y) * step(f.y, 0.90) * step(0.06, f.x) * step(f.x, 0.94);
			float mx = fract(f.x * 3.0);
			band *= step(0.07, mx) * step(mx, 0.93);
			vec3 warm = mix(lit_a, vec3(1.0, 0.95, 0.85), step(0.5, h2));
			col = mix(col, glass, band);
			col = mix(col, shop_color * 0.28, step(0.90, f.y));
			emis = warm * shop_glow * 0.2 * band * (0.55 + 0.45 * h1);
		} else if (yy < shop_h + 0.6) {
			float on = step(0.25, h1);
			float panel = step(0.05, f.x) * step(f.x, 0.95);
			col = mix(col, shop_color * 0.3, 0.8);
			emis = shop_color * shop_glow * 0.75 * on * panel;
		} else {
			vec2 w0 = (1.0 - win) * 0.5;
			float inwin = step(w0.x, f.x) * step(f.x, 1.0 - w0.x) * step(w0.y, f.y) * step(f.y, 1.0 - w0.y);
			float rail = step(f.y, 0.10);
			col = mix(col, col * 0.62, rail);
			vec3 lit = mix(lit_a, lit_b, step(0.82, h2));
			float on = step(h1, lit_ratio) * night;
			col = mix(col, glass, inwin);
			emis = lit * inwin * on * (0.8 + 0.5 * h2);
		}
	} else if (vnorm.y > 0.5) {
		col *= 0.78;
	}
	ALBEDO = col * (1.0 - 0.3 * wet);
	EMISSION = emis;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float t = ndl * ATTENUATION;
	float b1 = smoothstep(0.14, 0.18, t);
	float b2 = smoothstep(0.53, 0.57, t);
	if (LIGHT_IS_DIRECTIONAL) {
		vec3 tone = mix(shadow_tint, mix(mid_tint, vec3(1.0), b2), b1);
		DIFFUSE_LIGHT += tone * LIGHT_COLOR * light_gain;
	} else {
		DIFFUSE_LIGHT += LIGHT_COLOR * (b1 + b2) * 0.5 * light_gain;
	}
}
