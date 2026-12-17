shader_type canvas_item;
render_mode unshaded;

#include "res://Shaders/ConnectorStain.gdshaderinc"

varying vec2 local_position;
varying vec4 item_modulate;


void vertex() {
	local_position = VERTEX;
	item_modulate = COLOR;
}


void fragment() {
	COLOR = stained_connector(texture(TEXTURE, UV), item_modulate, UV, local_position);
}
