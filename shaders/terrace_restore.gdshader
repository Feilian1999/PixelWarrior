shader_type canvas_item;

// Keep the ruins indigo in shadow. Only the stone ramps change, so the
// local flowers, lamps and bridge markings keep their own color.
global uniform float world_restore;

void fragment() {
	vec3 c = COLOR.rgb;
	if (c.b > c.g && c.g < 0.55 && c.r < 0.55) {
		float step_level = floor(world_restore * 5.0) / 5.0;
		COLOR.rgb = mix(c, c * vec3(0.84, 1.36, 1.32), step_level);
	}
}
