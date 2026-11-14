// Shared cel-shading code for both styles.
//   style_anime = 0: bold cartoon (hard split, round painted highlight blob)
//   style_anime = 1: 80s anime cels (bluer shadows, pastel gloss bands, glass streaks)
// Files that #define PAINTED are "background art": in anime mode they get soft
// brushy shading and no ink lines (they don't write the cel stencil).
global uniform float style_anime;

uniform vec4 albedo : source_color = vec4(1.0);
// textured models (e.g. VRoid/VRM): albedo * texture, optional alpha cut-out
uniform sampler2D albedo_tex : source_color, hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float alpha_cut = 0.0;
uniform vec4 shadow_tone : source_color = vec4(0.58, 0.54, 0.80, 1.0);
uniform vec4 mid_tone : source_color = vec4(1.0);
uniform float mid_threshold = 0.3;
uniform float softness = 0.006;
uniform float highlight = 0.0;        // cartoon: hard white blob strength
uniform float highlight_size = 0.96;
uniform float gloss = 0.0;            // anime: glossy streaks (glass, canopies, visors)
uniform vec4 emission_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
// two-tone livery in mesh-local space: paint2 below a wavy y line, plus a chevron
// band (x: centre, y: half width, z: slope over |z|, w: on/off)
uniform vec4 paint2 : source_color = vec4(1.0);
uniform float paint2_below = -1000.0;
uniform vec4 chevron = vec4(0.0);

// VRoid-style painted anime face (heads only). Coordinates are the head loft's
// local space: x = height, y = forward, z = side.
uniform float face = 0.0;
uniform vec4 iris_color : source_color = vec4(0.25, 0.45, 0.75, 1.0);
uniform vec4 lash_color : source_color = vec4(0.12, 0.07, 0.1, 1.0);
uniform vec4 brow_color : source_color = vec4(0.25, 0.16, 0.14, 1.0);
uniform vec4 face_geo = vec4(0.068, 0.255, 0.046, 0.056); // eye centre x, y, half w, half h
uniform float eye_open = 1.0;
uniform float brow_tilt = 0.0;     // + = fierce (inner end low)
uniform float blush = 0.0;
uniform float mouth_open = 0.0;

varying vec3 wpos;
varying vec3 lpos;

vec3 paint_face(vec3 c, vec3 lp) {
	if (lp.y < 0.05) {
		return c;
	}
	vec2 p = vec2(abs(lp.z), lp.x);
	// --- eye
	vec2 q = (p - face_geo.xy) / face_geo.zw;
	float aa = fwidth(q.y) * 1.2 + 1e-4;
	float lash_y = mix(-0.55, 0.8 - 0.3 * q.x * q.x + 0.14 * q.x, eye_open);
	float low_y = -0.92 + 0.22 * q.x * q.x;
	float open = smoothstep(-aa, aa, lash_y - q.y) * smoothstep(-aa, aa, q.y - low_y) * smoothstep(-aa, aa, 1.0 - abs(q.x));
	vec3 e = vec3(0.98, 0.97, 0.95);
	vec2 iq = (q - vec2(0.0, -0.1)) / vec2(0.62, 0.95);
	float ir = length(iq);
	vec3 irc = mix(iris_color.rgb * 0.3, min(iris_color.rgb * 1.25, vec3(1.0)), smoothstep(0.55, -0.7, iq.y));
	irc = mix(irc, iris_color.rgb * 0.25, smoothstep(0.8, 1.0, ir));
	irc = mix(irc, vec3(0.04, 0.03, 0.07), 1.0 - smoothstep(0.32, 0.32 + aa * 2.0, length(iq * vec2(1.1, 0.9))));
	e = mix(e, irc, 1.0 - smoothstep(1.0 - aa, 1.0 + aa, ir));
	e *= mix(1.0, 0.78, smoothstep(lash_y - 0.45, lash_y, q.y));   // lash shadow on the eyeball
	e = mix(e, vec3(1.0), 1.0 - smoothstep(0.17, 0.17 + aa * 2.0, length(q - vec2(-0.2, 0.25))));
	e = mix(e, vec3(1.0), 1.0 - smoothstep(0.08, 0.08 + aa * 2.0, length(q - vec2(0.28, -0.45))));
	c = mix(c, e, open);
	// thick upper lash line that thickens into a wing at the outer corner
	float lw = 0.12 + 0.14 * smoothstep(0.2, 1.1, q.x);
	float lash = (1.0 - smoothstep(lw, lw + aa, abs(q.y - lash_y - 0.04))) * smoothstep(-1.08, -1.0, q.x) * (1.0 - smoothstep(1.2, 1.28, q.x));
	c = mix(c, lash_color.rgb, lash);
	float ll = (1.0 - smoothstep(0.05, 0.05 + aa, abs(q.y - low_y))) * smoothstep(0.15, 0.45, q.x) * (1.0 - smoothstep(0.85, 0.95, q.x));
	c = mix(c, lash_color.rgb * 1.5, ll * eye_open);
	// --- brow: thin tapered arc
	vec2 bq = (p - vec2(face_geo.x + 0.004, face_geo.y + face_geo.w * 1.75)) / vec2(face_geo.z * 1.15, 0.012);
	float baa = fwidth(bq.y) * 1.2 + 1e-4;
	float bcurve = bq.y + 0.6 * bq.x * bq.x - brow_tilt * bq.x * 1.4;
	float bw = 0.75 * (1.0 - 0.6 * smoothstep(-0.2, 1.0, bq.x));
	c = mix(c, brow_color.rgb, (1.0 - smoothstep(bw, bw + baa, abs(bcurve))) * (1.0 - smoothstep(0.95, 1.05, abs(bq.x))));
	// --- nose: a tiny shadow tick
	vec2 nq = (p - vec2(0.004, 0.19)) / vec2(0.006, 0.012);
	c *= 1.0 - 0.3 * (1.0 - smoothstep(0.8, 1.0, length(nq)));
	// --- mouth
	vec2 mq = (p - vec2(0.0, 0.128)) / vec2(0.026, 0.006);
	float maa = fwidth(mq.y) + 1e-4;
	float mline = (1.0 - smoothstep(0.7, 0.7 + maa, abs(mq.y + 0.35 * mq.x * mq.x))) * (1.0 - smoothstep(0.9, 1.0, abs(mq.x)));
	float mopen = (1.0 - smoothstep(1.0, 1.0 + maa, length(mq / vec2(0.7, 2.6 * mouth_open + 0.01)))) * step(0.01, mouth_open);
	c = mix(c, vec3(0.45, 0.2, 0.22), max(mline * 0.85, mopen));
	// --- blush
	c = mix(c, vec3(1.0, 0.55, 0.58), blush * 0.4 * (1.0 - smoothstep(0.3, 1.0, length((p - vec2(0.088, 0.2)) / vec2(0.034, 0.014)))));
	return c;
}

float tc_hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float tc_noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(tc_hash(i), tc_hash(i + vec2(1, 0)), f.x), mix(tc_hash(i + vec2(0, 1)), tc_hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	lpos = VERTEX;
}

void fragment() {
	vec4 tex = texture(albedo_tex, UV);
	if (alpha_cut > 0.0 && tex.a * albedo.a < alpha_cut) {
		discard;
	}
	vec3 c = albedo.rgb * tex.rgb;
	if (lpos.y < paint2_below + 0.05 * sin(lpos.x * 1.4)) {
		c = paint2.rgb;
	}
	if (chevron.w > 0.0) {
		float v = lpos.x + abs(lpos.z) * chevron.z - chevron.x;
		if (abs(v) < chevron.y && lpos.y > paint2_below) {
			c = paint2.rgb;
		}
	}
	if (face > 0.5) {
		c = paint_face(c, lpos);
	}
#ifdef PAINTED
	if (style_anime > 0.5) {
		// gouache-ish background: big soft colour drift + dry-brush streaks
		vec2 p = wpos.xz + wpos.y * 0.7;
		float big = tc_noise(p * 0.18) - 0.5;
		float brush = tc_noise(p * vec2(0.9, 5.0) + tc_noise(p * 0.5) * 2.0) - 0.5;
		c *= 1.0 + big * 0.22 + brush * 0.09;
		c = mix(c, c * vec3(0.92, 0.95, 1.08), clamp(-wpos.y * 0.08, 0.0, 0.5));
		// background paintings sit a step back: a bit darker and less saturated than cels
		float l = dot(c, vec3(0.3, 0.59, 0.11));
		c = mix(vec3(l), c, 0.78) * vec3(0.86, 0.88, 0.94);
	}
#endif
	ALBEDO = c;
	vec3 e = emission_color.rgb;
	if (style_anime > 0.5 && gloss > 0.0) {
		// cel-painted reflection streaks that follow the form (view-space normal)
		float s = NORMAL.x * 0.8 + NORMAL.y * 0.6;
		float band = step(0.55, s) * step(s, 0.68) + step(0.76, s) * step(s, 0.83) + step(0.9, s);
		e += vec3(band) * 0.75 * gloss;
	}
	EMISSION = e;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float soft = softness;
#ifdef PAINTED
	soft = mix(softness, 0.22, style_anime);
#endif
	float lit = smoothstep(0.0, soft, ndl);
	float mid = smoothstep(mid_threshold - soft, mid_threshold + soft, ndl);
	lit *= smoothstep(0.35, 0.65, ATTENUATION);
#ifdef PAINTED
	vec3 anime_sh = vec3(0.9, 0.94, 1.08);
#else
	// hue-preserving cel shadows: a darker, *more saturated* version of the
	// paint (blue hull -> deep blue, white -> cool lavender), like ink-and-paint
	vec3 anime_sh = pow(max(ALBEDO, vec3(0.001)), vec3(0.55)) * vec3(0.74, 0.78, 0.98) / max(shadow_tone.rgb, vec3(0.01));
#endif
	vec3 sh = shadow_tone.rgb * mix(vec3(1.0), anime_sh, style_anime);
	vec3 tone = mix(sh, mix(mid_tone.rgb, vec3(1.0), mid), lit);
	DIFFUSE_LIGHT += tone * LIGHT_COLOR / PI;
	vec3 h = normalize(LIGHT + VIEW);
	float nh = dot(NORMAL, h);
	if (style_anime > 0.5) {
#ifndef PAINTED
		// anime cels: a hard lighter band, then a sharp near-white gloss shape
		float band = step(0.8, nh) * lit;
		float glint = step(0.955, nh) * lit;
		// hard pale rim along silhouette edges that face the light
		float rim = step(0.7, 1.0 - max(dot(NORMAL, VIEW), 0.0)) * step(0.15, ndl) * lit;
		SPECULAR_LIGHT += (vec3(0.16) * band + vec3(0.3) * glint + vec3(0.38) * rim) * LIGHT_COLOR / PI;
#endif
	} else if (highlight > 0.0) {
		float s = smoothstep(highlight_size, highlight_size + 0.004, nh) * lit;
		SPECULAR_LIGHT += vec3(s * highlight) * LIGHT_COLOR / PI;
	}
}
