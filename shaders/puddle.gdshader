shader_type spatial;

uniform vec4 tint : source_color = vec4(0.35, 0.55, 0.7, 1.0);
uniform float amount = 1.0;
uniform float rain = 0.0;
uniform float phase = 0.0;

varying vec3 lpos;

void vertex() {
	lpos = VERTEX;
}

void fragment() {
	float r = length(lpos.xz);
	float rip = rain * pow(max(0.0, sin(r * 34.0 - TIME * 6.0 + phase)), 12.0) * smoothstep(1.0, 0.15, r);
	ALBEDO = tint.rgb * 0.45;
	EMISSION = tint.rgb * 0.55 + vec3(rip * 0.35);
	ROUGHNESS = 0.05;
	SPECULAR = 0.9;
	ALPHA = smoothstep(0.98, 0.9, r) * amount;
}
