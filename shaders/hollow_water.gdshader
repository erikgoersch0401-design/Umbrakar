shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, specular_schlick_ggx;

uniform sampler2D tex_normal_a : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_normal_b : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

uniform vec3 u_shallow_color : source_color = vec3(0.06, 0.30, 0.33);
uniform vec3 u_deep_color : source_color = vec3(0.02, 0.09, 0.17);
uniform vec3 u_foam_color : source_color = vec3(0.86, 0.92, 0.94);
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
	float amp = mix(0.015, 0.055, clamp(u_wind_strength, 0.0, 1.0)) * (1.0 - u_is_distant * 0.5);
	float w1 = sin(v_world_pos.x * 0.25 + TIME * 1.1) * cos(v_world_pos.z * 0.22 + TIME * 0.88);
	float w2 = sin((v_world_pos.x * 0.16 - v_world_pos.z * 0.29) + TIME * 1.38);
	VERTEX.y += (w1 * 0.65 + w2 * 0.35) * amp;
}

void fragment() {
	// DistantOcean darf NIEMALS von unten in Hoehlen als blaues Loch sichtbar sein
	if (u_is_distant > 0.5 && !FRONT_FACING) {
		discard;
	}
	float distant_fade = 1.0;
	if (u_is_distant > 0.5) {
		float dist_xz = length(v_world_pos.xz - u_ocean_center);
		if (dist_xz < u_ocean_inner_radius - 4.0) {
			discard;
		}
		distant_fade = smoothstep(u_ocean_inner_radius - 4.0, u_ocean_inner_radius + 14.0, dist_xz);
	}
	vec2 uv_a = v_world_pos.xz * 0.055 + vec2(TIME * 0.022, TIME * 0.013);
	vec2 uv_b = v_world_pos.xz * 0.082 + vec2(-TIME * 0.016, TIME * 0.025);

	vec3 n_a = texture(tex_normal_a, uv_a).rgb * 2.0 - 1.0;
	vec3 n_b = texture(tex_normal_b, uv_b).rgb * 2.0 - 1.0;
	vec3 n_blend = normalize(vec3((n_a.x + n_b.x) * 0.42, (n_a.y + n_b.y) * 0.42, 1.0));

	float cam_dist = length(VERTEX);
	float ripple_fade = 1.0 - smoothstep(45.0, 220.0, cam_dist);
	NORMAL_MAP = normalize(mix(vec3(0.5, 0.5, 1.0), n_blend * 0.5 + 0.5, mix(0.16, 0.72, ripple_fade)));
	NORMAL_MAP_DEPTH = mix(0.12, 0.44, ripple_fade);

	float depth_t = clamp(1.0 - exp(-v_depth * 0.30), 0.0, 1.0);
	vec3 water_col = mix(u_shallow_color, u_deep_color, depth_t);

	if (!FRONT_FACING) {
		// Blick von unter Wasser nach oben: ruhige tuerkis-blaue Wasseroberflaeche statt weissem Fleck
		ALBEDO = mix(vec3(0.05, 0.24, 0.31), vec3(0.18, 0.46, 0.56), 0.35 + (n_a.x * 0.5 + 0.5) * 0.25);
		ALPHA = 0.68;
		ROUGHNESS = 0.22;
		METALLIC = 0.0;
		SPECULAR = 0.35;
	} else {
		float ndv = clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
		float fresnel = pow(1.0 - ndv, 3.8);
		// Identisches Fresnel/Alpha fuer lokales Wasser & DistantOcean -> kein sichtbarer Kreis-Sprung!
		water_col = mix(water_col, u_sky_reflect, fresnel * 0.34);

		float foam = 0.0;
		if (u_is_distant < 0.5) {
			float wave_edge = sin(v_world_pos.x * 0.52 + v_world_pos.z * 0.42 + TIME * 1.9) * 0.14;
			float foam_band = 1.0 - smoothstep(0.05, 0.92, v_depth + wave_edge);
			float flow_streak = sin(v_world_pos.x * 0.38 - v_world_pos.z * 0.62 + TIME * 2.1) * 0.5 + 0.5;
			float foam_noise = clamp((n_a.x + n_b.y) * 0.5 + 0.52, 0.0, 1.0);
			foam = foam_band * smoothstep(0.24, 0.74, mix(foam_noise, flow_streak, 0.25)) * 0.84;
			water_col = mix(water_col, u_foam_color, foam);
		}

		float horizon_fade = mix(1.0, 1.0 - smoothstep(260.0, 520.0, cam_dist), u_is_distant);
		ALBEDO = water_col;
		ALPHA = mix(clamp(mix(0.46, 0.92, depth_t) + foam * 0.40, 0.38, 0.94), 0.96 * distant_fade * horizon_fade, u_is_distant);
		ROUGHNESS = mix(0.14, 0.42, foam);
		METALLIC = 0.02;
		SPECULAR = 0.58;
	}
}
