shader_type canvas_item;
render_mode unshaded;

#include "res://Shaders/ConnectorStain.gdshaderinc"

instance uniform float fill_ratio = 0.0;
instance uniform float brush_seed = 0.0;

uniform vec3 unpainted_color : source_color = vec3(0.68, 0.70, 0.73);
uniform float edge_roughness : hint_range(0.0, 0.06, 0.001) = 0.03;
uniform float brush_length : hint_range(0.0, 0.03, 0.001) = 0.012;

varying vec2 local_position;
varying vec4 item_modulate;


void vertex() {
	local_position = VERTEX;
	item_modulate = COLOR;
}


// 큰 굴곡에 가는 붓 자국을 겹친다. 시간이나 화면 위치가 바뀌어도 무늬는 고정된다.
float paint_mask(vec2 uv, float aa) {
	if (fill_ratio <= 0.0 || fill_ratio >= 1.0) {
		return clamp(fill_ratio, 0.0, 1.0);
	}

	float distance_to_edge = uv.x - fill_ratio;
	float reach = edge_roughness + brush_length;
	if (abs(distance_to_edge) > reach + aa) {
		return step(uv.x, fill_ratio);
	}

	float stroke = value_noise(vec2(brush_seed, uv.y * 9.0));
	float tufts = value_noise(vec2(brush_seed + 13.0, uv.y * 34.0));
	float bristles = value_noise(vec2(brush_seed + 31.0, uv.y * 115.0));
	float edge = (mix(stroke, tufts, 0.38) - 0.5) * 2.0 * edge_roughness;
	edge += (bristles - 0.5) * 2.0 * brush_length;

	// SSS에서도 오른쪽 끝에 칠하지 않은 부분을 남긴다.
	float limit = min(fill_ratio, 1.0 - fill_ratio) * 0.7;
	edge = clamp(edge, -limit, limit);
	return 1.0 - smoothstep(edge - aa, edge + aa, distance_to_edge);
}


void fragment() {
	float paint = paint_mask(UV, max(fwidth(UV.x) * 0.65, 0.00001));
	vec4 tint = vec4(mix(unpainted_color, item_modulate.rgb, paint), item_modulate.a);
	COLOR = stained_connector(texture(TEXTURE, UV), tint, UV, local_position);
}
