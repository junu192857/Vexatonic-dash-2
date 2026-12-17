shader_type canvas_item;
render_mode unshaded;

#include "res://Shaders/ConnectorStain.gdshaderinc"

instance uniform float fill_ratio = 0.0;
instance uniform float brush_seed = 0.0;

uniform float unpainted_lighten : hint_range(0.0, 1.0, 0.01) = 0.45;
uniform float paint_saturation : hint_range(1.0, 2.0, 0.01) = 1.2;
uniform float edge_roughness : hint_range(0.0, 0.06, 0.001) = 0.04;
uniform float brush_length : hint_range(0.0, 0.03, 0.001) = 0.002;
uniform sampler2D v_rank_gradient : source_color, filter_linear, repeat_disable;
uniform float v_rank_pipe_shading : hint_range(0.0, 1.0, 0.01) = 1.0;
uniform float v_rank_pulse_period : hint_range(0.5, 6.0, 0.1) = 2.0;
uniform float v_rank_pulse_strength : hint_range(0.0, 1.0, 0.01) = 0.9;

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
	vec4 base_color = texture(TEXTURE, UV);
	vec3 difficulty = item_modulate.rgb;
	float peak = max(difficulty.r, max(difficulty.g, difficulty.b));
	vec3 painted = max(mix(vec3(peak), difficulty, paint_saturation), vec3(0.0));

	if (fill_ratio >= 1.0) {
		// V랭크의 그라데이션 전체가 일반 페인트 색에 가까워졌다가 원래 색으로 돌아온다.
		float pulse = 0.5 - 0.5 * cos(TAU * TIME / v_rank_pulse_period);
		vec4 tint = texture(v_rank_gradient, UV);
		tint.rgb = mix(tint.rgb, painted, pulse * v_rank_pulse_strength);
		tint.a *= item_modulate.a;
		base_color.rgb = mix(vec3(1.0), base_color.rgb, v_rank_pipe_shading);
		COLOR = bordered_connector(base_color, tint, UV, local_position);
	} else {
		float paint = paint_mask(UV, max(fwidth(UV.x) * 0.65, 0.00001));
		vec3 unpainted = mix(difficulty, vec3(1.0), unpainted_lighten);
		vec4 tint = vec4(mix(unpainted, painted, paint), item_modulate.a);
		COLOR = stained_connector(base_color, tint, UV, local_position);
	}
}
