shader_type canvas_item;
render_mode unshaded;

uniform float stain_strength : hint_range(0.0, 0.3, 0.01) = 0.14;
uniform float border_width_px : hint_range(0.0, 8.0, 0.5) = 0.0;

varying vec2 world_position;
varying vec4 item_modulate;


float random_value(vec2 position) {
	return fract(sin(dot(position, vec2(127.1, 311.7))) * 43758.5453);
}


float value_noise(vec2 position) {
	vec2 cell = floor(position);
	vec2 fraction = fract(position);
	vec2 smooth_fraction = fraction * fraction * (3.0 - 2.0 * fraction);

	float top_left = random_value(cell);
	float top_right = random_value(cell + vec2(1.0, 0.0));
	float bottom_left = random_value(cell + vec2(0.0, 1.0));
	float bottom_right = random_value(cell + vec2(1.0, 1.0));

	return mix(
		mix(top_left, top_right, smooth_fraction.x),
		mix(bottom_left, bottom_right, smooth_fraction.x),
		smooth_fraction.y
	);
}


float layered_noise(vec2 position) {
	float result = 0.0;
	float amplitude = 0.5;

	for (int octave = 0; octave < 4; octave++) {
		result += value_noise(position) * amplitude;
		position = position * 2.03 + vec2(17.1, 9.2);
		amplitude *= 0.5;
	}

	return result;
}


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
	world_position = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	item_modulate = COLOR;
}


void fragment() {
	vec4 item_color = item_modulate;
	vec4 base_color = texture(TEXTURE, UV);

	float broad_noise = layered_noise(world_position * vec2(0.012, 0.018));
	float detail_noise = layered_noise(world_position * vec2(0.045, 0.07) + vec2(5.7, 13.4));
	float irregular_noise = broad_noise * 0.72 + detail_noise * 0.28;

	float broad_stains = smoothstep(0.57, 0.76, irregular_noise);
	float small_spots = smoothstep(0.7, 0.86, detail_noise);
	float lower_grime = smoothstep(0.68, 1.0, UV.y);
	float stain_amount = clamp(
		broad_stains * stain_strength
		+ small_spots * stain_strength * 0.35
		+ lower_grime * 0.025,
		0.0,
		0.2
	);

	vec3 stain_color = base_color.rgb * vec3(0.58, 0.52, 0.44);
	base_color.rgb = mix(base_color.rgb, stain_color, stain_amount);

	vec4 result = base_color * item_color;
	float border_mask = get_border_mask(UV);
	vec3 border_color = get_vivid_border_color(item_color.rgb);
	result.rgb = mix(result.rgb, border_color, border_mask);
	result.a = max(result.a, item_color.a * border_mask);
	COLOR = result;
}
