shader_type canvas_item;
render_mode unshaded;
// One ink line around everything drawn inside a CanvasGroup, with a hard edge, and a flash
// for hits. width is in screen pixels.

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;
uniform vec4 ink : source_color = vec4(0.23, 0.14, 0.09, 1.0);
uniform float width = 3.0;
uniform float flash = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);

void fragment() {
	vec4 c = textureLod(screen_texture, SCREEN_UV, 0.0);
	if (c.a > 0.0001) {
		c.rgb /= c.a;
	}
	float around = 0.0;
	for (int ring = 1; ring <= 2; ring++) {
		float r = width * float(ring) / 2.0;
		for (int i = 0; i < 16; i++) {
			float ang = 6.2831853 * (float(i) + 0.5 * float(ring)) / 16.0;
			vec2 off = vec2(cos(ang), sin(ang)) * r * SCREEN_PIXEL_SIZE;
			around = max(around, textureLod(screen_texture, SCREEN_UV + off, 0.0).a);
		}
	}
	float edge = smoothstep(0.35, 0.65, around);
	vec3 rgb = mix(ink.rgb, mix(c.rgb, flash_color.rgb, flash), c.a);
	COLOR = vec4(rgb, max(c.a, edge)) * COLOR;
}
