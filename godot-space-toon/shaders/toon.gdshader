// Cartoon cel shading: one hard light/shadow split, shadows multiplied by a
// saturated cool tone, optional hard "painted" highlight and flat emission.
shader_type spatial;
render_mode cull_back, ambient_light_disabled;

uniform vec4 albedo : source_color = vec4(1.0);
uniform vec4 shadow_tone : source_color = vec4(0.58, 0.54, 0.80, 1.0);
uniform vec4 mid_tone : source_color = vec4(1.0);   // set < 1 to enable a 3rd band
uniform float mid_threshold = 0.3;
uniform float softness = 0.006;
uniform float highlight = 0.0;        // strength of the hard white spec blob
uniform float highlight_size = 0.96;  // closer to 1 = smaller blob
uniform vec4 emission_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);

void fragment() {
	ALBEDO = albedo.rgb;
	EMISSION = emission_color.rgb;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float lit = smoothstep(0.0, softness, ndl);
	float mid = smoothstep(mid_threshold - softness, mid_threshold + softness, ndl);
	lit *= smoothstep(0.35, 0.65, ATTENUATION);
	vec3 tone = mix(shadow_tone.rgb, mix(mid_tone.rgb, vec3(1.0), mid), lit);
	DIFFUSE_LIGHT += tone * LIGHT_COLOR / PI;
	if (highlight > 0.0) {
		vec3 h = normalize(LIGHT + VIEW);
		float s = smoothstep(highlight_size, highlight_size + 0.004, dot(NORMAL, h)) * lit;
		SPECULAR_LIGHT += vec3(s * highlight) * LIGHT_COLOR / PI;
	}
}
