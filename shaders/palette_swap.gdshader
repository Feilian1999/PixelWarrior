shader_type canvas_item;
// Sprites are stored as index maps: gray = palette index * 17 (see tools/pixelize.py --index-out).
// `palette` is the theme's 16-color strip (assets/palettes/*.png).
// `color_restore` blends 0 = 褪色 (luminance only) -> 1 = full color.

uniform sampler2D palette : filter_nearest;
uniform float color_restore : hint_range(0.0, 1.0) = 1.0;
uniform float palette_size = 16.0;

varying vec4 modulate;

void vertex() {
	modulate = COLOR; // node modulate; in fragment() COLOR is already multiplied by the texture
}

void fragment() {
	vec4 src = texture(TEXTURE, UV);
	float idx = floor(src.r * 255.0 / 17.0 + 0.5);
	vec3 col = texture(palette, vec2((idx + 0.5) / palette_size, 0.5)).rgb;
	vec3 faded = vec3(dot(col, vec3(0.299, 0.587, 0.114)));
	COLOR = vec4(mix(faded, col, color_restore), src.a) * modulate;
}
