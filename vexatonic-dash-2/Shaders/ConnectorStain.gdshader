shader_type canvas_item;
render_mode unshaded;

#include "res://Shaders/LocalUiBorder.gdshaderinc"

uniform float stain_strength : hint_range(0.0, 1.0, 0.01) = 0.4;
uniform float border_width_px : hint_range(0.0, 8.0, 0.5) = 0.0;
uniform vec4 border_color : source_color = vec4(1.0);

varying vec2 local_position;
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


void vertex() {
	local_position = VERTEX;
	item_modulate = COLOR;
}


void fragment() {
	vec4 item_color = item_modulate;
	vec4 base_color = texture(TEXTURE, UV);

	float broad_noise = layered_noise(local_position * vec2(0.012, 0.018));
	float detail_noise = layered_noise(
    	local_position * vec2(0.045, 0.07) + vec2(5.7, 13.4)
	);
	float irregular_noise = broad_noise * 0.72 + detail_noise * 0.28;

	float broad_stains = smoothstep(0.50, 0.68, irregular_noise);
	float small_spots = smoothstep(0.62, 0.80, detail_noise);
	float lower_grime = smoothstep(0.68, 1.0, UV.y);
	float stain_amount = clamp(
    	broad_stains * stain_strength
    	+ small_spots * stain_strength * 0.4
    	+ lower_grime * 0.08,
    	0.0,
		0.5
	);

	vec3 stain_color = base_color.rgb * vec3(0.45, 0.38, 0.28);
	base_color.rgb = mix(base_color.rgb, stain_color, stain_amount);

	vec4 result = base_color * item_color;
	float border_mask = ui_inner_border_mask(UV, local_position, border_width_px);
	result.rgb = mix(result.rgb, border_color.rgb, border_mask);
	result.a = max(result.a, border_color.a * item_color.a * border_mask);
	COLOR = result;
}
