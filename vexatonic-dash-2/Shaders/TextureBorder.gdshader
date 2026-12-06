shader_type canvas_item;
render_mode unshaded;

uniform float border_width_px : hint_range(0.0, 8.0, 0.5) = 3.0;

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


vec3 get_vivid_border_color(vec3 tint) {
	float maximum_component = max(max(tint.r, tint.g), tint.b);
	return clamp(tint * 2.0 - vec3(maximum_component), vec3(0.0), vec3(1.0));
}


void vertex() {
	item_modulate = COLOR;
}


void fragment() {
	vec4 item_color = item_modulate;
	vec4 result = texture(TEXTURE, UV) * item_color;
	float border_mask = get_border_mask(UV);
	vec3 border_color = get_vivid_border_color(item_color.rgb);

	result.rgb = mix(result.rgb, border_color, border_mask);
	result.a = max(result.a, item_color.a * border_mask);
	COLOR = result;
}
