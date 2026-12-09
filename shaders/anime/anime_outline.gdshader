shader_type spatial;
render_mode cull_front, unshaded, depth_draw_opaque, fog_disabled;
// Inverted-hull ink line with constant screen-space thickness (pixels).
// radial_normals avoids cracks on hard-edged meshes (boxes, cylinders).

uniform vec3 ink : source_color = vec3(0.015, 0.015, 0.03);
uniform float thickness_px = 1.6;
uniform float importance = 1.0;
uniform float near_d = 8.0;
uniform float far_d = 60.0;
uniform bool radial_normals = true;
uniform vec3 radial_center = vec3(0.0, 0.0, 0.0);

void vertex() {
	vec3 n = NORMAL;
	if (radial_normals) {
		n = normalize(VERTEX - radial_center + vec3(0.00001));
	}
	vec4 mv = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec4 clip = PROJECTION_MATRIX * mv;
	vec3 vn = normalize(MODELVIEW_NORMAL_MATRIX * n);
	vec2 dir = (PROJECTION_MATRIX * vec4(vn, 0.0)).xy;
	dir = normalize(dir + vec2(0.00001));
	float fade = mix(1.0, 0.45, smoothstep(near_d, far_d, -mv.z));
	clip.xy += dir * thickness_px * importance * fade * 2.0 / VIEWPORT_SIZE * clip.w;
	POSITION = clip;
}

void fragment() {
	ALBEDO = ink;
}
