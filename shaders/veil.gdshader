shader_type canvas_item;
render_mode unshaded;

// Capture the completed world, including hand-drawn effects and particles.
// The HUD and touch controls are on higher canvas layers.
uniform sampler2D world : hint_screen_texture, filter_nearest, repeat_disable;

void fragment() {
	vec3 ink = textureLod(world, SCREEN_UV, 0.0).rgb;
	float gray = dot(ink, vec3(0.299, 0.587, 0.114));
	COLOR = vec4(vec3(gray), 1.0);
}
