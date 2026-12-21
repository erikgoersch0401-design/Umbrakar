shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, specular_schlick_ggx;

uniform vec3 u_deep_color : source_color = vec3(0.06, 0.16, 0.24);
uniform vec3 u_shallow_color : source_color = vec3(0.14, 0.33, 0.44);
uniform vec3 u_foam_color : source_color = vec3(0.76, 0.86, 0.92);

varying vec3 v_world_pos;
varying float v_foam;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_foam = COLOR.a;
	float wave = sin(v_world_pos.x * 0.25 + TIME * 0.95) * cos(v_world_pos.z * 0.22 + TIME * 0.85) * 0.05;
	VERTEX.y += wave;
}

void fragment() {
	float wx = v_world_pos.x;
	float wz = v_world_pos.z;
	float r1 = sin(wx * 0.7 + TIME * 1.15) * cos(wz * 0.65 - TIME * 0.9);
	float r2 = sin((wx - wz) * 1.2 - TIME * 1.4);
	float ripple = r1 * 0.5 + r2 * 0.5;

	vec3 n = normalize(vec3(r1 * 0.05, 1.0, r2 * 0.05));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);

	vec3 water_col = mix(u_deep_color, u_shallow_color, clamp(0.38 + ripple * 0.14, 0.0, 1.0));
	ALBEDO = water_col;
	ALPHA = 0.78;
	ROUGHNESS = 0.16;
	METALLIC = 0.10;
	SPECULAR = 0.75;
}
