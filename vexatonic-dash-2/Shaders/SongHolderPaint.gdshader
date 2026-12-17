shader_type canvas_item;
render_mode unshaded;

#include "res://Shaders/ConnectorStain.gdshaderinc"

instance uniform float fill_ratio = 0.0;
instance uniform float brush_seed = 0.0;

uniform float unpainted_lighten : hint_range(0.0, 1.0, 0.01) = 0.45;
uniform float paint_saturation : hint_range(1.0, 2.0, 0.01) = 1.2;
uniform float edge_roughness : hint_range(0.0, 0.06, 0.001) = 0.04;
uniform float brush_length : hint_range(0.0, 0.03, 0.001) = 0.002;
uniform float shine_strength : hint_range(0.0, 1.0, 0.01) = 0.55;
uniform float shine_period : hint_range(1.0, 6.0, 0.1) = 3.0;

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


float paint_shine(vec2 uv) {
	// 한 주기의 40% 동안만 사선 반사광이 지나가고 나머지 시간은 쉰다.
	float phase = fract(TIME / shine_period);
	if (phase >= 0.4) {
		return 0.0;
	}

	float center = mix(-0.25, 1.25, phase / 0.4);
	float offset = uv.x + (uv.y - 0.5) * 0.14 - center;
	float glow = 1.0 - smoothstep(0.0, 0.16, abs(offset));
	float streak = 1.0 - smoothstep(0.0, 0.035, abs(offset));
	float trail = 1.0 - smoothstep(0.0, 0.014, abs(offset + 0.07));
	return shine_strength * (0.45 * glow + 0.55 * streak + 0.25 * trail);
}


void fragment() {
	float paint = paint_mask(UV, max(fwidth(UV.x) * 0.65, 0.00001));
	// 난이도 색을 바탕으로 밝은 밑색과 채도가 높은 페인트 색을 만든다.
	vec3 difficulty = item_modulate.rgb;
	vec3 unpainted = mix(difficulty, vec3(1.0), unpainted_lighten);
	float peak = max(difficulty.r, max(difficulty.g, difficulty.b));
	vec3 painted = max(mix(vec3(peak), difficulty, paint_saturation), vec3(0.0));
	// SongHolder에서 V랭크만 100% 채운다. 얼룩과 테두리를 입히기 전에 반사광을 더한다.
	if (fill_ratio >= 1.0) {
		painted = mix(painted, vec3(1.0), paint_shine(UV));
	}
	vec4 tint = vec4(mix(unpainted, painted, paint), item_modulate.a);
	COLOR = stained_connector(texture(TEXTURE, UV), tint, UV, local_position);
}
