shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;
// Cheap fake reflection streak for wet roads: a vertical gradient quad laid on the road.

uniform vec3 tint : source_color = vec3(1.0, 0.6, 0.3);
uniform float energy = 1.0;
uniform float fade_power = 1.6;

void fragment() {
	float along = clamp(UV.y, 0.0, 1.0);
	float across = 1.0 - abs(UV.x - 0.5) * 2.0;
	float a = pow(1.0 - along, fade_power) * smoothstep(0.0, 0.6, across);
	ALBEDO = tint * energy * a;
}
