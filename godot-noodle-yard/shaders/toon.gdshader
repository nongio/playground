// Flat "illustration" shading: one hard light/shadow split plus an optional
// soft mid band so round things (heads, trees) still read as volumes.
shader_type spatial;
render_mode cull_back, specular_disabled, ambient_light_disabled;

uniform vec4 albedo : source_color = vec4(1.0);
// Multipliers applied to albedo in each band. Slightly cool/purple shadows
// keep the palette from going muddy.
uniform vec4 shadow_tone : source_color = vec4(0.68, 0.67, 0.80, 1.0);
uniform vec4 mid_tone : source_color = vec4(0.90, 0.89, 0.94, 1.0);
uniform float mid_threshold = 0.3;
uniform float softness = 0.02;

// Optional world-space stripes (mowed lawn, weatherboards, bricks rows...)
uniform float stripe_mix = 0.0;
uniform vec4 stripe_color : source_color = vec4(1.0);
uniform float stripe_width = 1.0;
uniform float stripe_angle = 0.0;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 c = albedo.rgb;
	if (stripe_mix > 0.0) {
		vec2 d = vec2(cos(stripe_angle), sin(stripe_angle));
		float x = dot(wpos.xz, d) / (stripe_width * 2.0);
		float s = fract(x);
		float aa = fwidth(x);
		float m = smoothstep(0.5 - aa, 0.5 + aa, s);
		c = mix(c, stripe_color.rgb, m * stripe_mix);
	}
	ALBEDO = c;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float lit = smoothstep(0.0, softness, ndl);
	float mid = smoothstep(mid_threshold - softness, mid_threshold + softness, ndl);
	lit *= smoothstep(0.35, 0.65, ATTENUATION);
	vec3 tone = mix(shadow_tone.rgb, mix(mid_tone.rgb, vec3(1.0), mid), lit);
	DIFFUSE_LIGHT += tone * LIGHT_COLOR / PI;
}
