shader_type canvas_item;
render_mode unshaded;

#include "res://Shaders/ConnectorStain.gdshaderinc"

instance uniform float fill_ratio = 0.0;
instance uniform float brush_seed = 0.0;

uniform vec3 unpainted_color : source_color = vec3(0.68, 0.70, 0.73);
uniform float edge_roughness : hint_range(0.0, 0.06, 0.001) = 0.04;
uniform float brush_length : hint_range(0.0, 0.03, 0.001) = 0.002;

varying vec2 local_position;
varying vec4 item_modulate;


void vertex() {
	local_position = VERTEX;
	item_modulate = COLOR;
}


// 곡마다 고정된 위상으로 큰 물결을 만들고 약한 붓 자국만 남긴다.
float paint_mask(vec2 uv, float aa) {
	if (fill_ratio <= 0.0 || fill_ratio >= 1.0) {
		return clamp(fill_ratio, 0.0, 1.0);
	}

	float distance_to_edge = uv.x - fill_ratio;
	float reach = edge_roughness + brush_length;
	if (abs(distance_to_edge) > reach + aa) {
		return step(uv.x, fill_ratio);
	}

	float phase = TAU * fract(brush_seed * 0.618034);
	float angle = uv.y * TAU;
	float wave = 0.7 * sin(2.0 * angle + phase) + 0.3 * sin(angle - phase);
	float brush = 2.0 * value_noise(vec2(brush_seed, uv.y * 12.0)) - 1.0;
	float edge = wave * edge_roughness + brush * brush_length;

	// SSS에서도 물결 꼭대기가 평평하게 잘리지 않도록 진폭 전체를 줄인다.
	float limit = min(fill_ratio, 1.0 - fill_ratio) * 0.7;
	edge *= min(1.0, limit / max(reach, 0.00001));
	return 1.0 - smoothstep(edge - aa, edge + aa, distance_to_edge);
}


void fragment() {
	float paint = paint_mask(UV, max(fwidth(UV.x) * 0.65, 0.00001));
	vec4 tint = vec4(mix(unpainted_color, item_modulate.rgb, paint), item_modulate.a);
	COLOR = stained_connector(texture(TEXTURE, UV), tint, UV, local_position);
}
