shader_type spatial;
render_mode blend_mix, cull_disabled, unshaded;

uniform vec4 core_color : source_color = vec4(0.45, 0.85, 1.0, 0.85);
uniform vec4 rim_color : source_color = vec4(0.95, 0.82, 0.45, 0.95);
uniform float open_amount : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 centered = UV * 2.0 - 1.0;
	float r = length(centered);
	float angle = atan(centered.y, centered.x);
	float swirl = sin(angle * 5.0 - TIME * 3.2 + r * 9.0) * 0.5 + 0.5;
	float rings = sin(r * 16.0 - TIME * 4.5) * 0.5 + 0.5;
	float edge = smoothstep(1.0, 0.25, r);
	vec3 col = mix(core_color.rgb, rim_color.rgb, swirl * 0.55 + rings * 0.25);
	ALBEDO = col * (1.2 + open_amount * 1.8);
	ALPHA = edge * (0.08 + open_amount * 0.78) * (0.65 + 0.35 * swirl);
}
