shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, specular_schlick_ggx;

uniform sampler2D tex_normal_a : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_normal_b : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

uniform vec3 u_shallow_color : source_color = vec3(0.09, 0.35, 0.36);
uniform vec3 u_deep_color : source_color = vec3(0.04, 0.13, 0.21);
uniform vec3 u_foam_color : source_color = vec3(0.82, 0.89, 0.92);
uniform vec3 u_sky_reflect : source_color = vec3(0.50, 0.68, 0.82);
uniform float u_wind_strength = 0.35;
uniform float u_is_distant = 0.0;
uniform vec2 u_ocean_center = vec2(0.0, 0.0);
uniform float u_ocean_inner_radius = 80.0;

varying vec3 v_world_pos;
varying float v_depth;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_depth = mix(max(0.0, COLOR.r * 16.0), 16.0, u_is_distant);
	float amp = mix(0.02, 0.075, clamp(u_wind_strength, 0.0, 1.0)) * (1.0 - u_is_distant * 0.5);
	float w1 = sin(v_world_pos.x * 0.25 + TIME * 1.1) * cos(v_world_pos.z * 0.22 + TIME * 0.88);
	float w2 = sin((v_world_pos.x * 0.16 - v_world_pos.z * 0.29) + TIME * 1.38);
	VERTEX.y += (w1 * 0.65 + w2 * 0.35) * amp;
}

void fragment() {
	if (u_is_distant > 0.5 && length(v_world_pos.xz - u_ocean_center) < u_ocean_inner_radius) {
		discard;
	}
	vec2 uv_a = v_world_pos.xz * 0.055 + vec2(TIME * 0.022, TIME * 0.013);
	vec2 uv_b = v_world_pos.xz * 0.082 + vec2(-TIME * 0.016, TIME * 0.025);

	vec3 n_a = texture(tex_normal_a, uv_a).rgb * 2.0 - 1.0;
	vec3 n_b = texture(tex_normal_b, uv_b).rgb * 2.0 - 1.0;
	vec3 n_blend = normalize(vec3((n_a.x + n_b.x) * 0.44, (n_a.y + n_b.y) * 0.44, 1.0));

	float cam_dist = length(VERTEX);
	float ripple_fade = 1.0 - smoothstep(40.0, 220.0, cam_dist);
	NORMAL_MAP = normalize(mix(vec3(0.5, 0.5, 1.0), n_blend * 0.5 + 0.5, mix(0.18, 0.85, ripple_fade)));
	NORMAL_MAP_DEPTH = mix(0.16, 0.60, ripple_fade);

	float depth_t = clamp(1.0 - exp(-v_depth * 0.30), 0.0, 1.0);
	vec3 water_col = mix(u_shallow_color, u_deep_color, depth_t);

	float ndv = clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	float fresnel = pow(1.0 - ndv, 3.8);
	float fresnel_strength = mix(0.46, 0.24, u_is_distant);
	water_col = mix(water_col, u_sky_reflect, fresnel * fresnel_strength);

	float foam = 0.0;
	if (u_is_distant < 0.5) {
		float wave_edge = sin(v_world_pos.x * 0.52 + v_world_pos.z * 0.42 + TIME * 1.9) * 0.14;
		float foam_band = 1.0 - smoothstep(0.05, 0.68, v_depth + wave_edge);
		float foam_noise = clamp((n_a.x + n_b.y) * 0.5 + 0.52, 0.0, 1.0);
		foam = foam_band * smoothstep(0.28, 0.78, foam_noise) * 0.85;
		water_col = mix(water_col, u_foam_color, foam);
	}

	ALBEDO = water_col;
	ALPHA = mix(clamp(mix(0.46, 0.92, depth_t) + foam * 0.42, 0.38, 0.96), 0.98, u_is_distant);
	ROUGHNESS = mix(0.06, 0.38, foam);
	METALLIC = 0.04;
	SPECULAR = 0.86;
}
