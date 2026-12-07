// For quads whose UV spans 0..1, both derivatives contain the same screen
// transform. Dividing them recovers the drawn quad's size in local pixels.
vec2 ui_local_quad_size(vec2 uv, vec2 local_units_per_screen_px) {
	return local_units_per_screen_px / max(fwidth(uv), vec2(0.0000001));
}


float ui_inner_border_mask(vec2 uv, vec2 local_position, float width_px) {
	if (width_px <= 0.0) {
		return 0.0;
	}

	vec2 local_units_per_screen_px = fwidth(local_position);
	vec2 local_size = ui_local_quad_size(uv, local_units_per_screen_px);
	vec2 edge_distance = min(uv, vec2(1.0) - uv) * local_size;
	// Only the antialiasing transition tracks screen pixels, not the width.
	vec2 aa = max(local_units_per_screen_px * 0.5, vec2(0.0001));
	vec2 mask = vec2(1.0) - smoothstep(vec2(width_px) - aa, vec2(width_px) + aa, edge_distance);
	return max(mask.x, mask.y);
}
