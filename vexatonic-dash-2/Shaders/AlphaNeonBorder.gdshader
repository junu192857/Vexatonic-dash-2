shader_type canvas_item;
render_mode unshaded;

#include "res://Shaders/LocalUiBorder.gdshaderinc"

uniform vec4 neon_color : source_color = vec4(1.0, 0.86, 0.16, 1.0);
uniform float frame_width_px : hint_range(0.0, 12.0, 0.5) = 2.0;
uniform float neon_width_px : hint_range(0.5, 12.0, 0.5) = 3.0;
uniform float glow_radius_px : hint_range(0.5, 24.0, 0.5) = 7.0;
uniform float glow_strength : hint_range(0.0, 1.0, 0.01) = 0.22;

varying vec2 local_position;
varying vec4 item_modulate;

void vertex() {
	local_position = VERTEX;
	item_modulate = COLOR;
}

const vec2 EDGE_DIRECTIONS[8] = vec2[8](
	vec2(1.0, 0.0), vec2(-1.0, 0.0), vec2(0.0, 1.0), vec2(0.0, -1.0),
	vec2(0.70710678, 0.70710678), vec2(-0.70710678, -0.70710678),
	vec2(0.70710678, -0.70710678), vec2(-0.70710678, 0.70710678)
);

void fragment() {
	vec4 surface = texture(TEXTURE, UV);
	vec2 local_size = max(ui_local_quad_size(UV, fwidth(local_position)), vec2(1.0));
	vec2 px = 1.0 / local_size;
	float line_end = frame_width_px + neon_width_px;
	float radii[4] = float[4](frame_width_px, line_end, line_end + glow_radius_px * 0.5, line_end + glow_radius_px);
	float masks[4] = float[4](0.0, 0.0, 0.0, 0.0);
	if (surface.a > 0.0) {
		for (int ring = 0; ring < 4; ring++) {
			if (radii[ring] <= 0.0) {
				continue;
			}
			float lowest = 1.0;
			for (int i = 0; i < 8; i++) {
				vec2 sample_uv = UV + EDGE_DIRECTIONS[i] * px * radii[ring];
				// Treat out-of-bounds samples as transparent; the profile
				// texture can touch the edges of the TextureRect.
				if (any(lessThan(sample_uv, vec2(0.0))) || any(greaterThan(sample_uv, vec2(1.0)))) {
					lowest = 0.0;
					break;
				}
				lowest = min(lowest, texture(TEXTURE, sample_uv).a);
			}
			masks[ring] = 1.0 - lowest;
		}
		float line_mask = clamp(masks[1] - masks[0], 0.0, 1.0);
		float halo = max(masks[2] - masks[1], 0.0) * 0.7 + max(masks[3] - masks[1], 0.0) * 0.3;
		surface.rgb = mix(surface.rgb, neon_color.rgb, halo * glow_strength * neon_color.a);
		surface.rgb = mix(surface.rgb, neon_color.rgb, line_mask * neon_color.a);
	}
	// Keep the original alpha silhouette and portrait intact.
	COLOR = surface * item_modulate;
}
