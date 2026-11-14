// Fullscreen pass: bold cartoon ink lines from depth + reconstructed normals.
// Works in Compatibility (no normal buffer needed) and Forward+/Mobile.
shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;

uniform vec4 ink_color : source_color = vec4(0.06, 0.04, 0.09, 1.0);
uniform float line_px = 1.1;          // base line thickness
uniform float silhouette_boost = 2.2; // silhouettes thicker than inner creases
uniform float depth_threshold = 0.08;
uniform float normal_threshold = 0.45;
uniform float wobble_px = 0.0;        // >0 for hand-drawn line boil
uniform float boil_fps = 5.0;
uniform float vignette = 0.12;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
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

float depth_edge(vec2 uv, vec2 o, mat4 ip) {
	vec3 c = view_pos(uv, ip);
	vec3 l = view_pos(uv - vec2(o.x, 0.0), ip);
	vec3 r = view_pos(uv + vec2(o.x, 0.0), ip);
	vec3 d = view_pos(uv - vec2(0.0, o.y), ip);
	vec3 u = view_pos(uv + vec2(0.0, o.y), ip);
	// second derivative: zero on any plane, spikes at silhouettes
	float lap = max(abs(l.z + r.z - 2.0 * c.z), abs(u.z + d.z - 2.0 * c.z));
	return smoothstep(depth_threshold, depth_threshold * 1.6, lap);
}

void vertex() {
	POSITION = vec4(VERTEX.xy, 0.0, 1.0);
}

void fragment() {
	vec2 px = 1.0 / VIEWPORT_SIZE;
	vec2 uv = SCREEN_UV;
	vec2 suv = uv;
	if (wobble_px > 0.0) {
		float frame = floor(TIME * boil_fps);
		vec2 wob = vec2(vnoise(uv * vec2(14.0, 9.0) + frame * 3.1),
				vnoise(uv * vec2(9.0, 14.0) + frame * 1.7 + 11.0)) - 0.5;
		suv += wob * 2.0 * wobble_px * px;
	}
	vec2 o = px * line_px;
	float edge = depth_edge(suv, o * silhouette_boost, INV_PROJECTION_MATRIX);

	vec3 nc = view_normal(suv, px, INV_PROJECTION_MATRIX);
	vec3 nl = view_normal(suv - vec2(o.x, 0.0), px, INV_PROJECTION_MATRIX);
	vec3 nd = view_normal(suv - vec2(0.0, o.y), px, INV_PROJECTION_MATRIX);
	vec3 nr = view_normal(suv + vec2(o.x, 0.0), px, INV_PROJECTION_MATRIX);
	vec3 nu = view_normal(suv + vec2(0.0, o.y), px, INV_PROJECTION_MATRIX);
	float ndiff = max(max(1.0 - dot(nc, nl), 1.0 - dot(nc, nd)), max(1.0 - dot(nc, nr), 1.0 - dot(nc, nu)));
	edge = max(edge, smoothstep(normal_threshold, normal_threshold * 1.5, ndiff));

	vec3 col = textureLod(screen_tex, uv, 0.0).rgb;
	col = mix(col, ink_color.rgb, edge * ink_color.a);
	vec2 vc = uv - 0.5;
	col *= 1.0 - vignette * dot(vc, vc) * 1.6;
	ALBEDO = col;
}
