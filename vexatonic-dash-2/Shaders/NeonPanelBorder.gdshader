shader_type canvas_item;
render_mode unshaded;

#include "res://Shaders/LocalUiBorder.gdshaderinc"

uniform vec4 frame_color : source_color = vec4(0.035, 0.052, 0.09, 1.0);
uniform vec4 neon_color : source_color = vec4(1.0, 0.86, 0.22, 1.0);
uniform float frame_width_px : hint_range(0.0, 32.0, 0.5) = 12.0;
uniform float neon_width_px : hint_range(1.0, 16.0, 0.5) = 4.0;
uniform float neon_corner_radius_px : hint_range(0.0, 64.0, 0.5) = 14.0;
uniform float glow_radius_px : hint_range(1.0, 24.0, 0.5) = 7.0;
uniform float glow_strength : hint_range(0.0, 1.0, 0.01) = 0.24;

varying vec2 local_position;


void vertex() {
	local_position = VERTEX;
}


void fragment() {
	// The existing texture and modulate already make up the input COLOR.
	vec4 fill = COLOR;
	vec2 local_units_per_screen_px = fwidth(local_position);
	vec2 panel_size_px = ui_local_quad_size(UV, local_units_per_screen_px);
	float half_neon = neon_width_px * 0.5;
	vec2 panel_half_size = panel_size_px * 0.5;
	vec2 neon_half_size = max(panel_half_size - vec2(frame_width_px + half_neon), vec2(0.5));
	float radius = min(neon_corner_radius_px, min(neon_half_size.x, neon_half_size.y));
	vec2 center_px = (UV - vec2(0.5)) * panel_size_px;

	// One rounded contour keeps the frame's inner edge, line, and halo aligned.
	vec2 q = abs(center_px) - neon_half_size + vec2(radius);
	float signed_distance = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - radius;
	float distance_to_neon = abs(signed_distance);

	float aa = max(0.5 * max(local_units_per_screen_px.x, local_units_per_screen_px.y), 0.0001);
	float frame_mask = smoothstep(half_neon - aa, half_neon + aa, signed_distance);
	float line_mask = 1.0 - smoothstep(half_neon - aa, half_neon + aa, distance_to_neon);
	float glow = 1.0 - smoothstep(half_neon, half_neon + glow_radius_px, distance_to_neon);

	vec3 surface = mix(fill.rgb, frame_color.rgb, frame_mask * frame_color.a);
	// Draw the halo here so the panel does not depend on a WorldEnvironment.
	surface = mix(surface, neon_color.rgb, glow * glow_strength * neon_color.a);
	COLOR = vec4(mix(surface, neon_color.rgb, line_mask * neon_color.a), fill.a);
}
