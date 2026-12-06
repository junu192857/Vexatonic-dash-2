shader_type canvas_item;
render_mode unshaded;

uniform float border_width_px : hint_range(0.0, 8.0, 0.5) = 3.0;
uniform vec4 border_color : source_color = vec4(1.0);

varying vec4 item_modulate;


float get_border_mask(vec2 uv) {
	if (border_width_px <= 0.0) {
		return 0.0;
	}

	vec2 uv_pixel_size = max(fwidth(uv), vec2(0.000001));
	vec2 edge_distance_px = min(uv, vec2(1.0) - uv) / uv_pixel_size;
	float nearest_edge_px = min(edge_distance_px.x, edge_distance_px.y);
	return 1.0 - smoothstep(border_width_px - 1.0, border_width_px, nearest_edge_px);
}


void vertex() {
	item_modulate = COLOR;
}


void fragment() {
	vec4 item_color = item_modulate;
	vec4 result = texture(TEXTURE, UV) * item_color;
	float border_mask = get_border_mask(UV);

	result.rgb = mix(result.rgb, border_color.rgb, border_mask);
	result.a = max(result.a, border_color.a * item_color.a * border_mask);
	COLOR = result;
}
