shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_toon, specular_toon;

uniform vec4 albedo_color : source_color = vec4(0.8, 0.8, 0.8, 1.0);
uniform vec4 shadow_tint : source_color = vec4(0.32, 0.36, 0.52, 1.0);
uniform vec4 rim_color : source_color = vec4(1.0, 0.95, 0.82, 1.0);
uniform float rim_strength : hint_range(0.0, 2.0) = 0.22;
uniform float rim_power : hint_range(1.0, 8.0) = 3.4;
uniform float roughness_val : hint_range(0.0, 1.0) = 0.88;
uniform float specular_strength : hint_range(0.0, 1.0) = 0.08;
uniform float hit_flash : hint_range(0.0, 1.0) = 0.0;
uniform vec4 emission_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float emission_strength : hint_range(0.0, 5.0) = 0.0;
uniform bool use_vertex_color = false;

void fragment() {
	vec3 base = albedo_color.rgb;
	if (use_vertex_color) {
		base *= COLOR.rgb;
	}
	ALBEDO = mix(base, vec3(1.0, 0.92, 0.85), hit_flash);
	ROUGHNESS = roughness_val;
	METALLIC = 0.0;
	EMISSION = emission_color.rgb * emission_strength + vec3(1.0, 0.35, 0.25) * hit_flash * 0.7;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float atten = ATTENUATION;
	float lit = ndl * atten;

	// 3-band Ghibli cel shading with soft painterly transitions
	float band_mid = smoothstep(-0.08, 0.08, lit);
	float band_high = smoothstep(0.35, 0.52, lit);

	vec3 dark_col = ALBEDO * shadow_tint.rgb;
	vec3 mid_col = ALBEDO * mix(shadow_tint.rgb, vec3(1.0), 0.72);
	vec3 high_col = ALBEDO * 1.08;

	vec3 shaded = mix(dark_col, mid_col, band_mid);
	shaded = mix(shaded, high_col, band_high);

	// Painterly backlit rim halo
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), rim_power);
	float rim_mask = smoothstep(0.25, 0.75, fresnel) * smoothstep(-0.2, 0.4, ndl) * atten;
	vec3 rim = rim_color.rgb * rim_mask * rim_strength;

	// Subtle crisp toon specular
	vec3 half_vec = normalize(LIGHT + VIEW);
	float ndh = max(dot(NORMAL, half_vec), 0.0);
	float spec = smoothstep(0.92, 0.96, ndh) * specular_strength * atten;

	DIFFUSE_LIGHT += (shaded * LIGHT_COLOR / PI) + rim * LIGHT_COLOR * 0.35;
	SPECULAR_LIGHT += vec3(spec * 0.22) * LIGHT_COLOR;
}
