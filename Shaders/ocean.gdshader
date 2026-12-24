shader_type canvas_item;
// The sea printed on the board: navy ink from the north-west to the south-east, broad low-frequency
// variation in the ink, and an engraved swell of fine wave lines broken into strokes. Still, but for
// a drift of 0.02 a second. The lamp over the board tints it with the season and dims and cools it
// after dark, as MapView.lamp() does the printing (MapView.sea() sets these from the palette).

uniform vec4 ink_nw : source_color = vec4(0.063, 0.125, 0.298, 1.0);
uniform vec4 ink_se : source_color = vec4(0.039, 0.086, 0.212, 1.0);
uniform vec4 swell_color : source_color = vec4(0.714, 0.776, 0.949, 1.0);
uniform float swell_strength = 0.07;
uniform float dark = 0.0;
uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 night : source_color = vec4(0.043, 0.078, 0.188, 1.0);
uniform vec2 size = vec2(2000.0, 1200.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
			   mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

void fragment() {
	vec2 w = UV * size;
	vec3 col = mix(ink_nw.rgb, ink_se.rgb, clamp((UV.x + UV.y) * 0.5, 0.0, 1.0));
	// Broad variation in the ink.
	float n = vnoise(w / 520.0) * 0.6 + vnoise(w / 190.0 + 7.3) * 0.4;
	col *= 0.93 + n * 0.14;
	// The engraved swell: lines 12 units apart with a gentle wobble, broken into strokes.
	float drift = TIME * 0.02;
	float y = w.y / 12.0 + sin(w.x / 58.0 + vnoise(w / 260.0) * 5.0) * 0.55 + drift;
	float d = abs(fract(y) - 0.5) * 12.0;
	float line = 1.0 - smoothstep(0.3, 0.95, d);
	line *= smoothstep(0.45, 0.7, vnoise(w / 46.0 + vec2(drift, 0.0)));
	col = mix(col, swell_color.rgb, line * swell_strength);
	// The lamp.
	col = clamp(col * tint.rgb, 0.0, 1.0);
	col = mix(col * (1.0 - dark), night.rgb, dark * 0.3);
	COLOR = vec4(col, 1.0);
}
