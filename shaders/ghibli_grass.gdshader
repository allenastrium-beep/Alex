shader_type spatial;
render_mode cull_disabled, diffuse_toon;

uniform vec4 root_color : source_color = vec4(0.18, 0.36, 0.16, 1.0);
uniform vec4 tip_color : source_color = vec4(0.56, 0.78, 0.34, 1.0);
uniform float wind_speed = 1.8;
uniform float wind_strength = 0.22;
uniform float wind_scale = 0.14;

varying float v_height;

void vertex() {
	v_height = clamp(VERTEX.y, 0.0, 1.0);
	vec3 world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float gust = sin(TIME * wind_speed + world_pos.x * wind_scale + world_pos.z * wind_scale * 0.7)
		+ 0.4 * cos(TIME * wind_speed * 1.6 + world_pos.z * wind_scale * 1.3);
	VERTEX.x += gust * wind_strength * v_height * v_height;
	VERTEX.z += gust * wind_strength * 0.5 * v_height * v_height;
}

void fragment() {
	ALBEDO = mix(root_color.rgb, tip_color.rgb, smoothstep(0.0, 1.0, v_height));
	ROUGHNESS = 0.9;
}
