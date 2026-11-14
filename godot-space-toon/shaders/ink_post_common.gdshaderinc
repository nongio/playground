// Fullscreen ink + film pass. Drawn twice with stencil tests:
//   CEL_PASS  -> pixels of cel objects: always inked
//   otherwise -> background pixels: inked in cartoon style, clean painted in anime style
// Depth-based edges work in Compatibility (no normal buffer needed) and Forward+/Mobile.
global uniform float style_anime;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;

// cartoon style
uniform vec4 ink_color : source_color = vec4(0.06, 0.04, 0.09, 1.0);
uniform float line_px = 1.1;
uniform float silhouette_boost = 2.2;
// anime style
uniform vec4 anime_ink : source_color = vec4(0.10, 0.07, 0.16, 1.0);
uniform float anime_line_px = 1.0;
uniform float anime_silhouette_boost = 2.1;
uniform float grain = 0.07;
uniform float halation = 0.55;
uniform float chroma_px = 0.9;
uniform float weave_px = 0.6;

uniform float depth_threshold = 0.08;
uniform float normal_threshold = 0.45;
uniform float vignette = 0.12;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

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

vec3 view_normal(vec2 uv, vec2 px, mat4 ip) {
	vec3 c = view_pos(uv, ip);
	vec3 r = view_pos(uv + vec2(px.x, 0.0), ip);
	vec3 u = view_pos(uv + vec2(0.0, px.y), ip);
	return normalize(cross(r - c, u - c));
}

float edges(vec2 uv, vec2 px, float lp, float boost, mat4 ip) {
	vec2 o = px * lp * boost;
	vec3 c = view_pos(uv, ip);
	vec3 l = view_pos(uv - vec2(o.x, 0.0), ip);
	vec3 r = view_pos(uv + vec2(o.x, 0.0), ip);
	vec3 d = view_pos(uv - vec2(0.0, o.y), ip);
	vec3 u = view_pos(uv + vec2(0.0, o.y), ip);
	// second derivative of depth: zero on any plane, spikes at silhouettes
	float lap = max(abs(l.z + r.z - 2.0 * c.z), abs(u.z + d.z - 2.0 * c.z));
	float e = smoothstep(depth_threshold, depth_threshold * 1.6, lap);
	o = px * lp;
	vec3 nc = view_normal(uv, px, ip);
	float nd = max(max(1.0 - dot(nc, view_normal(uv - vec2(o.x, 0.0), px, ip)),
				1.0 - dot(nc, view_normal(uv - vec2(0.0, o.y), px, ip))),
			max(1.0 - dot(nc, view_normal(uv + vec2(o.x, 0.0), px, ip)),
				1.0 - dot(nc, view_normal(uv + vec2(0.0, o.y), px, ip))));
	return max(e, smoothstep(normal_threshold, normal_threshold * 1.5, nd));
}

void vertex() {
	POSITION = vec4(VERTEX.xy, 0.0, 1.0);
}

void fragment() {
	float anime = style_anime;
	vec2 px = 1.0 / VIEWPORT_SIZE;
	vec2 uv = SCREEN_UV;
	float frame = floor(TIME * 24.0);

	// film gate weave: the whole frame jitters a fraction of a pixel
	vec2 weave = (vec2(hash(vec2(frame, 1.0)), hash(vec2(frame, 7.0))) - 0.5) * weave_px * px * anime;
	vec2 suv = uv + weave;

	vec3 col;
	if (anime > 0.5) {
		// slight chromatic misregistration, like layered cels on film
		vec2 ca = vec2(chroma_px, 0.0) * px;
		col = vec3(textureLod(screen_tex, suv + ca, 0.0).r,
				textureLod(screen_tex, suv, 0.0).g,
				textureLod(screen_tex, suv - ca, 0.0).b);
	} else {
		col = textureLod(screen_tex, uv, 0.0).rgb;
	}

#ifdef CEL_PASS
	float draw_lines = 1.0;
#else
	float draw_lines = 1.0 - anime;
#endif
	if (draw_lines > 0.0) {
		float lp = mix(line_px, anime_line_px, anime);
		float boost = mix(silhouette_boost, anime_silhouette_boost, anime);
		float e = edges(suv, px, lp, boost, INV_PROJECTION_MATRIX) * draw_lines;
		// anime ink is a dark, slightly coloured version of what's under it
		vec3 ink = mix(ink_color.rgb, mix(anime_ink.rgb, col * 0.25, 0.4), anime);
		col = mix(col, ink, e);
	}

	if (anime > 0.5) {
		// halation: bright areas bleed a warm glow, plus a little overall softness
		vec3 blur = textureLod(screen_tex, suv, 3.5).rgb;
		vec3 wide = textureLod(screen_tex, suv, 5.0).rgb;
		col += max(wide - 0.55, 0.0) * vec3(1.0, 0.8, 0.7) * halation;
		col = mix(col, blur, 0.08);
		// faded film grade: lifted navy blacks, slightly warm mids
		col = col * vec3(0.94, 0.93, 0.9) + vec3(0.03, 0.035, 0.07);
		float luma = dot(col, vec3(0.3, 0.59, 0.11));
		col = mix(vec3(luma), col, 0.92);
		// grain + rare dust specks
		float g = hash(floor(uv * VIEWPORT_SIZE / 1.5) + frame * 1.37) - 0.5;
		col += g * grain;
		vec2 dc = floor(uv * vec2(90.0, 50.0));
		float dust = step(0.9993, hash(dc + frame * 3.1));
		col = mix(col, vec3(0.95, 0.93, 0.85), dust * step(length(fract(uv * vec2(90.0, 50.0)) - 0.5), 0.12));
	}

	vec2 vc = uv - 0.5;
	col *= 1.0 - mix(vignette, vignette * 2.0, anime) * dot(vc, vc) * 1.6;
	ALBEDO = col;
}
