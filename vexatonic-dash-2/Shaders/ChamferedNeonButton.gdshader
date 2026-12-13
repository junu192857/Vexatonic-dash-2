shader_type canvas_item;
render_mode unshaded;

#include "res://Shaders/LocalUiBorder.gdshaderinc"

uniform vec4 frame_color : source_color = vec4(0.035, 0.052, 0.09, 1.0);
uniform vec4 neon_color : source_color = vec4(1.0, 0.86, 0.22, 1.0);
uniform float corner_cut_px : hint_range(0.0, 120.0, 0.5) = 24.0;
uniform float frame_width_px : hint_range(0.0, 24.0, 0.5) = 6.0;
uniform float neon_width_px : hint_range(0.5, 12.0, 0.5) = 2.5;
uniform float glow_radius_px : hint_range(0.5, 24.0, 0.5) = 6.0;
uniform float glow_strength : hint_range(0.0, 1.0, 0.01) = 0.24;

varying vec2 local_position;
varying vec4 vertex_color;

instance uniform float active_amount = 0.0;

void vertex() {
	local_position = VERTEX;
	vertex_color = COLOR;
}


void fragment() {
	vec2 units_per_screen_px = fwidth(local_position);
	vec2 button_size_px = ui_local_quad_size(UV, units_per_screen_px);
	float cut = clamp(corner_cut_px, 0.0, min(button_size_px.x, button_size_px.y));
	vec2 p = UV * button_size_px;
	vec2 far_edge = button_size_px - p;
	float rect_distance = min(min(p.x, p.y), min(far_edge.x, far_edge.y));
	// Normalize the diagonal's normal so an inset is the same width on all five edges.
	float chamfer_distance = (far_edge.x + far_edge.y - cut) * 0.70710678;
	float edge_distance = cut > 0.0 ? min(rect_distance, chamfer_distance) : rect_distance;
	// Only the antialiasing ramp depends on screen pixels; all insets use local pixels.
	float aa = max(0.5 * max(units_per_screen_px.x, units_per_screen_px.y), 0.0001);
	float line_end = frame_width_px + neon_width_px;
	float line_enter = smoothstep(frame_width_px - aa, frame_width_px + aa, edge_distance);
	float line_exit = smoothstep(line_end - aa, line_end + aa, edge_distance);
	float line_mask = clamp(line_enter - line_exit, 0.0, 1.0);
	float distance_to_line = max(max(frame_width_px - edge_distance, edge_distance - line_end), 0.0);
	float halo_mask = 1.0 - smoothstep(0.0, glow_radius_px, distance_to_line);
	vec4 fill = texture(TEXTURE, UV);
	float phase = fract(TIME / 1.5);
	float center = mix(-0.35, 1.35, phase);
	float axis = UV.x + (UV.y - 0.5) * 0.22; // 빛을 살짝 사선으로
	float band = 1.0 - smoothstep(0.0, 0.22, abs(axis - center));
	fill.rgb = mix(fill.rgb, vec3(0.23, 0.32, 0.45), band * 0.16 * active_amount);
	vec4 surface = mix(frame_color, fill, line_exit);
	surface.rgb = mix(surface.rgb, neon_color.rgb, halo_mask * glow_strength * neon_color.a);
	surface.rgb = mix(surface.rgb, neon_color.rgb, line_mask * neon_color.a);
	float silhouette = smoothstep(-aa, aa, edge_distance);
	COLOR = vec4(surface.rgb, surface.a * silhouette) * vertex_color;
}
