shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, specular_schlick_ggx;

uniform sampler2D tex_normal_a : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_normal_b : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

uniform vec3 u_shallow_color : source_color = vec3(0.14, 0.46, 0.49);
uniform vec3 u_deep_color : source_color = vec3(0.05, 0.16, 0.26);
uniform vec3 u_foam_color : source_color = vec3(0.84, 0.91, 0.95);
uniform vec3 u_sky_reflect : source_color = vec3(0.55, 0.72, 0.86);
uniform float u_wind_strength = 0.35;

varying vec3 v_world_pos;
varying float v_depth;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_depth = max(0.0, COLOR.r * 16.0);
	float amp = mix(0.025, 0.09, clamp(u_wind_strength, 0.0, 1.0));
	float w1 = sin(v_world_pos.x * 0.28 + TIME * 1.15) * cos(v_world_pos.z * 0.24 + TIME * 0.92);
	float w2 = sin((v_world_pos.x * 0.18 - v_world_pos.z * 0.32) + TIME * 1.45);
	VERTEX.y += (w1 * 0.65 + w2 * 0.35) * amp;
}

void fragment() {
	vec2 uv_a = v_world_pos.xz * 0.065 + vec2(TIME * 0.024, TIME * 0.015);
	vec2 uv_b = v_world_pos.xz * 0.092 + vec2(-TIME * 0.019, TIME * 0.028);

	vec3 n_a = texture(tex_normal_a, uv_a).rgb * 2.0 - 1.0;
	vec3 n_b = texture(tex_normal_b, uv_b).rgb * 2.0 - 1.0;
	vec3 n_blend = normalize(vec3((n_a.x + n_b.x) * 0.42, (n_a.y + n_b.y) * 0.42, 1.0));

	// Distanz-Daempfung gegen jedes Flimmern / Moire in der Ferne
	float cam_dist = length(VERTEX);
	float ripple_fade = 1.0 - smoothstep(35.0, 140.0, cam_dist);
	NORMAL_MAP = normalize(mix(vec3(0.5, 0.5, 1.0), n_blend * 0.5 + 0.5, mix(0.22, 0.88, ripple_fade)));
	NORMAL_MAP_DEPTH = mix(0.18, 0.65, ripple_fade);

	// Lesbare Tiefe: flach klar tuerkis, tief sattes Nordisch-Blau
	float depth_t = clamp(1.0 - exp(-v_depth * 0.28), 0.0, 1.0);
	vec3 water_col = mix(u_shallow_color, u_deep_color, depth_t);

	// Fresnel-Spiegelung des Himmels
	float ndv = clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	float fresnel = pow(1.0 - ndv, 3.6);
	water_col = mix(water_col, u_sky_reflect, fresnel * 0.52);

	// Sanfte, lebendige Schaumkante am Ufer (kein Punktmuster!)
	float wave_edge = sin(v_world_pos.x * 0.55 + v_world_pos.z * 0.45 + TIME * 2.0) * 0.16;
	float foam_band = 1.0 - smoothstep(0.05, 0.72, v_depth + wave_edge);
	float foam_noise = clamp((n_a.x + n_b.y) * 0.5 + 0.55, 0.0, 1.0);
	float foam = foam_band * smoothstep(0.25, 0.78, foam_noise) * 0.88;
	water_col = mix(water_col, u_foam_color, foam);

	ALBEDO = water_col;
	ALPHA = clamp(mix(0.42, 0.90, depth_t) + foam * 0.45, 0.35, 0.96);
	ROUGHNESS = mix(0.08, 0.42, foam);
	METALLIC = 0.05;
	SPECULAR = 0.82;
}
