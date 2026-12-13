shader_type canvas_item;
render_mode unshaded;

#include "res://Shaders/LocalUiBorder.gdshaderinc"

uniform float border_width_px : hint_range(0.0, 8.0, 0.5) = 3.0;
uniform vec4 border_color : source_color = vec4(1.0);

varying vec4 item_modulate;
varying vec2 local_position;


void vertex() {
	local_position = VERTEX;
	item_modulate = COLOR;
}


void fragment() {
	vec4 item_color = item_modulate;
	vec4 result = texture(TEXTURE, UV) * item_color;
	float border_mask = ui_inner_border_mask(UV, local_position, border_width_px);

	result.rgb = mix(result.rgb, border_color.rgb, border_mask);
	result.a = max(result.a, border_color.a * item_color.a * border_mask);
	COLOR = result;
}
