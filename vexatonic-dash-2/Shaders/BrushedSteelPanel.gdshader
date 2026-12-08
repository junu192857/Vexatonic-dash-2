shader_type canvas_item;
render_mode unshaded;

#include "res://Shaders/LocalUiBorder.gdshaderinc"

uniform float border_width_px : hint_range(0.0, 8.0, 0.5) = 2.0;
uniform vec4 border_color : source_color = vec4(1.0);
uniform float brush_strength : hint_range(0.0, 0.12, 0.005) = 0.045;

varying vec2 local_position;
varying vec4 item_modulate;


void vertex() {
	local_position = VERTEX;
	item_modulate = COLOR;
}


float cell_tone(vec2 cell) {
	return fract(sin(dot(cell, vec2(127.1, 311.7))) * 43758.5453);
}


void fragment() {
	// Long, fine strokes in local pixels. Soften them when rendered below pixel scale.
	vec2 brush = local_position / vec2(54.0, 2.5);
	vec2 cell = floor(brush);
	vec2 blend = smoothstep(vec2(0.0), vec2(1.0), fract(brush));
	float row_a = mix(cell_tone(cell), cell_tone(cell + vec2(1.0, 0.0)), blend.x);
	float row_b = mix(cell_tone(cell + vec2(0.0, 1.0)), cell_tone(cell + vec2(1.0)), blend.x);
	float detail = 1.0 - smoothstep(0.42, 0.82, fwidth(brush.y));
	float brushed_grain = (mix(row_a, row_b, blend.y) - 0.5) * 2.0 * brush_strength * detail;
	vec4 steel = texture(TEXTURE, UV);
	steel.rgb = clamp(steel.rgb + vec3(brushed_grain), vec3(0.0), vec3(1.0));
	float rim = ui_inner_border_mask(UV, local_position, border_width_px);
	COLOR = vec4(mix(steel.rgb, border_color.rgb, rim * border_color.a), steel.a) * item_modulate;
}
