shader_type canvas_item;
// Film-look finishing: grade, mild chromatic aberration, vignette and grain at film cadence.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float saturation = 1.05;
uniform float contrast = 1.06;
uniform vec3 lift : source_color = vec3(0.0, 0.01, 0.03);
uniform vec3 gain : source_color = vec3(1.0, 1.0, 1.0);
uniform float grain = 0.03;
uniform float ca = 0.0012;
uniform float vignette = 0.30;
uniform float cadence = 12.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 d = uv - 0.5;
	float r = texture(screen_tex, uv + d * ca).r;
	float g = texture(screen_tex, uv).g;
	float b = texture(screen_tex, uv - d * ca).b;
	vec3 col = vec3(r, g, b);
	col = col * gain + lift;
	float l = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(vec3(l), col, saturation);
	col = (col - 0.5) * contrast + 0.5;
	float v = smoothstep(0.85, 0.25, length(d * vec2(1.1, 1.0)));
	col *= mix(1.0 - vignette, 1.0, v);
	float gt = floor(TIME * cadence);
	float n = hash(floor(uv * vec2(640.0, 360.0)) + gt) - 0.5;
	col += n * grain;
	COLOR = vec4(max(col, vec3(0.0)), 1.0);
}
