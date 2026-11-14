// Camera-attached backdrop: gradient space, soft nebula blobs, twinkling stars.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

uniform vec4 top_color : source_color = vec4(0.06, 0.03, 0.15, 1.0);
uniform vec4 bottom_color : source_color = vec4(0.17, 0.07, 0.30, 1.0);
uniform vec4 nebula_a : source_color = vec4(0.42, 0.13, 0.48, 1.0);
uniform vec4 nebula_b : source_color = vec4(0.09, 0.32, 0.42, 1.0);
global uniform float style_anime;
uniform vec2 scroll = vec2(0.0);
uniform float aspect = 1.8;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float stars(vec2 p, float density, float size, float t) {
	vec2 cell = floor(p * density);
	vec2 f = fract(p * density);
	float h = hash(cell);
	vec2 c = vec2(hash(cell + 3.1), hash(cell + 7.7)) * 0.6 + 0.2;
	float d = length(f - c);
	float tw = 0.6 + 0.4 * step(0.5, hash(cell + t));
	return step(0.965, h) * (1.0 - smoothstep(size * 0.6, size, d)) * tw;
}

void fragment() {
	vec2 uv = vec2(UV.x * aspect, UV.y) + scroll;
	float t = floor(TIME * 3.0);
	vec3 c = mix(top_color.rgb, bottom_color.rgb, UV.y);
	// posterised nebula: flat cartoon blobs, not smoky gradients
	float n = vnoise(uv * 2.2) * 0.6 + vnoise(uv * 5.0) * 0.4;
	// cartoon: posterised flat blobs. anime: soft airbrushed painted clouds
	c = mix(c, nebula_a.rgb, mix(step(0.62, n), smoothstep(0.45, 0.8, n), style_anime) * 0.55);
	float m = vnoise(uv * 1.7 + 9.0) * 0.6 + vnoise(uv * 4.3 + 2.0) * 0.4;
	c = mix(c, nebula_b.rgb, mix(step(0.66, m), smoothstep(0.5, 0.85, m), style_anime) * 0.5);
	c *= 1.0 + (vnoise(uv * vec2(3.0, 18.0)) - 0.5) * 0.12 * style_anime; // brush streaks
	float s = stars(uv, 40.0, 0.12, t) + stars(uv + 5.0, 18.0, 0.09, t + 1.0) * 1.2;
	c = mix(c, vec3(1.0, 0.97, 0.88), clamp(s, 0.0, 1.0));
	ALBEDO = c;
}
