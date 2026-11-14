// Fullscreen pass: draws ink lines from depth + reconstructed normals, makes
// them "boil" a few times a second like hand-drawn animation, and adds paper grain.
// Works in Compatibility (no normal buffer needed) and Forward+/Mobile.
shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;

uniform vec4 ink_color : source_color = vec4(0.16, 0.13, 0.13, 1.0);
uniform float line_px = 1.3;
uniform float depth_threshold = 0.08;
uniform float normal_threshold = 0.35;
uniform float wobble_px = 0.9;
uniform float boil_fps = 5.0;
uniform float grain = 0.035;
uniform float vignette = 0.18;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x),
			mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

vec3 view_pos(vec2 uv, mat4 inv_proj) {
	float d = texture(depth_tex, uv).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 ndc = vec3(uv, d) * 2.0 - 1.0;
#else
	vec3 ndc = vec3(uv * 2.0 - 1.0, d);
#endif
	vec4 v = inv_proj * vec4(ndc, 1.0);
	return v.xyz / v.w;
}

vec3 view_normal(vec2 uv, vec2 px, mat4 inv_proj) {
	vec3 c = view_pos(uv, inv_proj);
	vec3 r = view_pos(uv + vec2(px.x, 0.0), inv_proj);
	vec3 u = view_pos(uv + vec2(0.0, px.y), inv_proj);
	return normalize(cross(r - c, u - c));
}

void vertex() {
	POSITION = vec4(VERTEX.xy, 0.0, 1.0);
}

void fragment() {
	vec2 px = 1.0 / VIEWPORT_SIZE;
	float frame = floor(TIME * boil_fps);
	vec2 uv = SCREEN_UV;

	// line boil: shift where we *sample* edges by a low-frequency noise field
	vec2 wob = vec2(vnoise(uv * vec2(14.0, 9.0) + frame * 3.1),
			vnoise(uv * vec2(9.0, 14.0) + frame * 1.7 + 11.0)) - 0.5;
	vec2 suv = uv + wob * 2.0 * wobble_px * px;
	vec2 o = px * line_px;

	vec3 c = view_pos(suv, INV_PROJECTION_MATRIX);
	vec3 l = view_pos(suv - vec2(o.x, 0.0), INV_PROJECTION_MATRIX);
	vec3 r = view_pos(suv + vec2(o.x, 0.0), INV_PROJECTION_MATRIX);
	vec3 d = view_pos(suv - vec2(0.0, o.y), INV_PROJECTION_MATRIX);
	vec3 u = view_pos(suv + vec2(0.0, o.y), INV_PROJECTION_MATRIX);

	// second derivative of depth: zero on any plane, spikes at silhouettes
	float lap = max(abs(l.z + r.z - 2.0 * c.z), abs(u.z + d.z - 2.0 * c.z));
	float depth_edge = smoothstep(depth_threshold, depth_threshold * 1.6, lap);

	// creases: compare reconstructed normals across the pixel
	vec3 nc = view_normal(suv, px, INV_PROJECTION_MATRIX);
	vec3 nl = view_normal(suv - vec2(o.x, 0.0), px, INV_PROJECTION_MATRIX);
	vec3 nd = view_normal(suv - vec2(0.0, o.y), px, INV_PROJECTION_MATRIX);
	float ndiff = max(1.0 - dot(nc, nl), 1.0 - dot(nc, nd));
	float normal_edge = smoothstep(normal_threshold, normal_threshold * 1.5, ndiff);

	float edge = max(depth_edge, normal_edge);

	vec3 col = textureLod(screen_tex, uv, 0.0).rgb;
	col = mix(col, ink_color.rgb, edge * ink_color.a);

	// paper: fine grain + faint fibres, then a soft vignette
	float g = hash(floor(uv * VIEWPORT_SIZE) + frame * 0.37) - 0.5;
	float fib = vnoise(uv * VIEWPORT_SIZE * vec2(0.08, 0.5)) - 0.5;
	col *= 1.0 + g * grain + fib * grain * 0.6;
	vec2 vc = uv - 0.5;
	col *= 1.0 - vignette * dot(vc, vc) * 1.6;

	ALBEDO = col;
}
