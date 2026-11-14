// Shared cel-shading code for both styles.
//   style_anime = 0: bold cartoon (hard split, round painted highlight blob)
//   style_anime = 1: 80s anime cels (bluer shadows, pastel gloss bands, glass streaks)
// Files that #define PAINTED are "background art": in anime mode they get soft
// brushy shading and no ink lines (they don't write the cel stencil).
global uniform float style_anime;

uniform vec4 albedo : source_color = vec4(1.0);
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

varying vec3 wpos;
varying vec3 lpos;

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
	vec3 c = albedo.rgb;
	if (lpos.y < paint2_below + 0.05 * sin(lpos.x * 1.4)) {
		c = paint2.rgb;
	}
	if (chevron.w > 0.0) {
		float v = lpos.x + abs(lpos.z) * chevron.z - chevron.x;
		if (abs(v) < chevron.y && lpos.y > paint2_below) {
			c = paint2.rgb;
		}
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
