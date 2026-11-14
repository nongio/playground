// Pool-tile water: flat blue, a wobbling tile grid and drifting highlight dashes.
shader_type spatial;
render_mode unshaded, cull_disabled;

uniform vec4 water_color : source_color = vec4(0.20, 0.39, 0.55, 1.0);
uniform vec4 grid_color : source_color = vec4(0.30, 0.51, 0.67, 1.0);
uniform vec4 glint_color : source_color = vec4(0.62, 0.78, 0.88, 1.0);
uniform float tile_size = 1.3;
uniform float line_px = 1.2;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	float t = floor(TIME * 6.0) / 6.0; // stepped, like hand-animated frames
	vec2 p = wpos.xz / tile_size;
	p += 0.06 * vec2(sin(p.y * 1.7 + t * 1.3), sin(p.x * 1.3 + t * 1.1));
	vec2 g = abs(fract(p + 0.5) - 0.5);
	vec2 fw = fwidth(p) * line_px;
	float grid = 1.0 - min(smoothstep(fw.x * 0.5, fw.x * 1.5, g.x), smoothstep(fw.y * 0.5, fw.y * 1.5, g.y));

	// little dashes of reflected light
	vec2 q = wpos.xz * vec2(0.35, 1.4) + vec2(t * 0.25, 0.0);
	vec2 cell = floor(q);
	float on = step(0.93, hash(cell));
	vec2 f = fract(q);
	float dash = on * step(0.2, f.x) * step(f.x, 0.8) * step(0.45, f.y) * step(f.y, 0.55);

	vec3 c = mix(water_color.rgb, grid_color.rgb, grid);
	c = mix(c, glint_color.rgb, dash);
	ALBEDO = c;
}
