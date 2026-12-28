shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, specular_schlick_ggx;

uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler2D tex_water_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_normal_a : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_normal_b : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

uniform vec3 u_shallow_color : source_color = vec3(0.03, 0.28, 0.32);
uniform vec3 u_deep_color : source_color = vec3(0.010, 0.055, 0.125);
uniform vec3 u_sky_reflect : source_color = vec3(0.45, 0.66, 0.84);
uniform float u_wind_strength = 0.35;
uniform float u_emissive_boost = 0.0;
uniform float u_is_distant = 0.0;
uniform vec2 u_ocean_center = vec2(0.0, 0.0);
uniform float u_ocean_inner_radius = 80.0;
uniform float u_use_chunk_mask = 0.0;
uniform sampler2D u_loaded_chunk_mask : filter_nearest, repeat_disable;
uniform vec2 u_mask_origin_chunk = vec2(0.0, 0.0);
uniform float u_mask_size = 128.0;
uniform float u_anim_time = 0.0;

varying vec3 v_world_pos;
varying float v_depth;

float _chunk_loaded_at(vec2 wxz) {
	vec2 c_coord = floor(wxz / 16.0);
	vec2 m_uv = (c_coord - u_mask_origin_chunk + 0.5) / max(u_mask_size, 1.0);
	if (m_uv.x < 0.0 || m_uv.x > 1.0 || m_uv.y < 0.0 || m_uv.y > 1.0) {
		return 0.0;
	}
	return texture(u_loaded_chunk_mask, m_uv).r;
}

float _linear_scene_depth(vec2 suv, float frag_view_z, mat4 inv_proj) {
	float raw_depth = texture(depth_tex, suv).r;
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 ndc = vec3(suv * 2.0 - 1.0, raw_depth * 2.0 - 1.0);
	#else
	vec3 ndc = vec3(suv * 2.0 - 1.0, raw_depth);
	#endif
	vec4 view_p = inv_proj * vec4(ndc, 1.0);
	view_p.xyz /= max(abs(view_p.w), 0.0001) * (view_p.w >= 0.0 ? 1.0 : -1.0);
	return max(0.0, (-view_p.z) - frag_view_z);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_depth = mix(max(0.0, COLOR.r * 16.0), 16.0, u_is_distant);
	float amp = mix(0.015, 0.055, clamp(u_wind_strength, 0.0, 1.0)) * (1.0 - u_is_distant * 0.5);
	float w1 = sin(v_world_pos.x * 0.25 + u_anim_time * 1.1) * cos(v_world_pos.z * 0.22 + u_anim_time * 0.88);
	float w2 = sin((v_world_pos.x * 0.16 - v_world_pos.z * 0.29) + u_anim_time * 1.38);
	VERTEX.y += (w1 * 0.65 + w2 * 0.35) * amp;
}

void fragment() {
	// DistantOcean darf NIEMALS von unten in Hoehlen als blaues Loch sichtbar sein
	if (u_is_distant > 0.5 && !FRONT_FACING) {
		discard;
	}
	float distant_fade = 1.0;
	if (u_is_distant > 0.5) {
		if (u_use_chunk_mask > 0.5) {
			float l0 = _chunk_loaded_at(v_world_pos.xz + vec2(-4.0, -4.0));
			float l1 = _chunk_loaded_at(v_world_pos.xz + vec2(4.0, -4.0));
			float l2 = _chunk_loaded_at(v_world_pos.xz + vec2(-4.0, 4.0));
			float l3 = _chunk_loaded_at(v_world_pos.xz + vec2(4.0, 4.0));
			if (min(min(l0, l1), min(l2, l3)) > 0.5) {
				discard;
			}
			distant_fade = 1.0;
		} else {
			float dist_xz = length(v_world_pos.xz - u_ocean_center);
			if (dist_xz < u_ocean_inner_radius - 4.0) {
				discard;
			}
			distant_fade = smoothstep(u_ocean_inner_radius - 4.0, u_ocean_inner_radius + 14.0, dist_xz);
		}
	}

	float wind_t = mix(0.65, 1.45, clamp(u_wind_strength, 0.0, 1.0));
	vec2 uv_a = v_world_pos.xz * 0.036 + vec2(u_anim_time * 0.015, u_anim_time * 0.009) * wind_t;
	vec2 uv_b = v_world_pos.xz * 0.068 + vec2(-u_anim_time * 0.012, u_anim_time * 0.018) * wind_t;

	vec3 n_a = texture(tex_normal_a, uv_a).rgb * 2.0 - 1.0;
	vec3 n_b = texture(tex_normal_b, uv_b).rgb * 2.0 - 1.0;
	vec3 n_blend = normalize(vec3((n_a.x + n_b.x) * 0.56, (n_a.y + n_b.y) * 0.56, 1.0));

	vec2 uv_alb_a = v_world_pos.xz * 0.028 + vec2(u_anim_time * 0.010, u_anim_time * 0.006) * wind_t + n_b.xy * 0.018;
	vec2 uv_alb_b = v_world_pos.xz * 0.052 + vec2(-u_anim_time * 0.008, u_anim_time * 0.011) * wind_t + n_a.xy * 0.014;
	vec3 alb_tex = mix(texture(tex_water_albedo, uv_alb_a).rgb, texture(tex_water_albedo, uv_alb_b).rgb, 0.45);

	float cam_dist = length(VERTEX);
	float ripple_fade = 1.0 - smoothstep(70.0, 320.0, cam_dist);
	NORMAL_MAP = normalize(mix(vec3(0.5, 0.5, 1.0), n_blend * 0.5 + 0.5, mix(0.26, 0.90, ripple_fade)));
	NORMAL_MAP_DEPTH = mix(0.22, 0.68, ripple_fade);

	float eff_depth = v_depth;
	if (u_is_distant < 0.5) {
		float frag_vz = -VERTEX.z;
		float scene_depth = _linear_scene_depth(SCREEN_UV, frag_vz, INV_PROJECTION_MATRIX);
		float depth_blend = clamp(scene_depth, 0.0, 32.0);
		eff_depth = mix(v_depth, depth_blend, smoothstep(0.0, 0.25, depth_blend) * (1.0 - smoothstep(180.0, 320.0, cam_dist)));
		if (scene_depth < 0.01 && v_depth > 0.08) {
			eff_depth = v_depth;
		}
	}

	// Beer-Lambert Tiefenabsorption: klares Tuerkis-Smaragd am Ufer -> sattes nordisches Schieferblau draussen
	float depth_t = clamp(1.0 - exp(-eff_depth * 0.30), 0.0, 1.0);
	vec3 absorption = exp(-eff_depth * vec3(0.46, 0.16, 0.09));
	vec3 base_col = mix(u_shallow_color, u_deep_color, depth_t);
	vec3 water_col = mix(base_col, base_col * (0.52 + alb_tex * 2.15) + alb_tex * 0.16, 0.64);

	// Dezente Sonnenlicht-Kaustik in flachem klarem Wasser (< 4.5 m)
	if (u_is_distant < 0.5 && eff_depth < 4.5) {
		float caustic_mask = (1.0 - smoothstep(0.3, 4.5, eff_depth)) * smoothstep(0.05, 0.45, eff_depth);
		float caustic_wave = smoothstep(0.42, 0.88, 0.5 + 0.5 * (n_a.x * n_b.y + n_b.x * n_a.y) * 2.8);
		water_col += vec3(0.09, 0.24, 0.26) * caustic_mask * caustic_wave * 0.52;
	}

	if (!FRONT_FACING) {
		// Blick von unter Wasser nach oben: ruhige tuerkis-blaue Wasseroberflaeche statt weissem Fleck
		ALBEDO = mix(vec3(0.04, 0.26, 0.38), vec3(0.16, 0.50, 0.64), 0.38 + (n_a.x * 0.5 + 0.5) * 0.25);
		ALPHA = 0.74;
		ROUGHNESS = 0.12;
		METALLIC = 0.0;
		SPECULAR = 0.52;
	} else {
		float ndv = clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
		float fresnel = 0.02 + 0.98 * pow(1.0 - ndv, 4.2);

		// Echte Screen-Space-Brechung im flachen/mittleren Nahwasser mit Schutz vor Vordergrund-Blutungen
		if (u_is_distant < 0.5 && eff_depth < 6.5 && cam_dist < 190.0) {
			vec2 refr_off = n_blend.xy * clamp(eff_depth * 0.0085, 0.0, 0.018) * ripple_fade;
			vec2 refr_uv = clamp(SCREEN_UV + refr_off, vec2(0.002), vec2(0.998));
			float refr_depth = _linear_scene_depth(refr_uv, -VERTEX.z, INV_PROJECTION_MATRIX);
			if (refr_depth < 0.02) {
				refr_uv = SCREEN_UV;
			}
			vec3 under_col = texture(screen_tex, refr_uv).rgb;
			vec3 refracted = under_col * absorption + base_col * (vec3(1.0) - absorption) * 0.65;
			float refr_w = (1.0 - smoothstep(1.2, 6.5, eff_depth)) * (1.0 - smoothstep(110.0, 190.0, cam_dist)) * 0.72;
			water_col = mix(water_col, refracted, refr_w);
		}

		// Dynamische Schlick-Fresnel-Himmelsreflexion + klar ablesbare Wasserlinie
		water_col = mix(water_col, u_sky_reflect, clamp(0.08 + fresnel * 0.58, 0.0, 0.62));

		// Feiner organischer Kontakt-Uferschaum (nur in der flachen 0.01..0.68 m Kontaktzone, keine harte Linie)
		float foam_mask = 0.0;
		if (u_is_distant < 0.5 && eff_depth < 0.82) {
			float shore_band = smoothstep(0.01, 0.08, eff_depth) * (1.0 - smoothstep(0.24, 0.68, eff_depth));
			float wave_a = sin(v_world_pos.x * 1.15 + v_world_pos.z * 0.85 - u_anim_time * 1.7 + n_a.x * 2.2) * 0.5 + 0.5;
			float wave_b = sin(v_world_pos.z * 1.45 - v_world_pos.x * 0.92 + u_anim_time * 1.2 + n_b.y * 2.4) * 0.5 + 0.5;
			float foam_noise = mix(wave_a, wave_b, 0.5) * 0.7 + (n_a.x * 0.5 + 0.5) * 0.3;
			foam_mask = shore_band * smoothstep(0.50, 0.82, foam_noise) * 0.62;
			water_col = mix(water_col, vec3(0.84, 0.91, 0.94), foam_mask);
		}

		float shore_alpha = smoothstep(0.0, 0.22, eff_depth);
		float shore_glint = smoothstep(0.01, 0.12, eff_depth) * (1.0 - smoothstep(0.24, 0.85, eff_depth));
		water_col = mix(water_col, mix(vec3(0.20, 0.52, 0.62), u_sky_reflect, 0.55), shore_glint * (0.34 + fresnel * 0.24));
		float local_alpha = mix(0.60, 0.94, depth_t) * mix(0.58, 1.0, shore_alpha);
		float horizon_fade = mix(1.0, 1.0 - smoothstep(780.0, 1180.0, cam_dist), u_is_distant);
		float min_local_a = (v_depth > 0.02) ? 0.40 : 0.18;

		ALBEDO = water_col;
		EMISSION = mix(u_shallow_color, u_deep_color, depth_t * 0.65) * u_emissive_boost;
		ALPHA = mix(clamp(local_alpha + fresnel * 0.26 * shore_alpha + foam_mask * 0.22, min_local_a, 0.96), 0.93 * distant_fade * horizon_fade, u_is_distant);
		ROUGHNESS = mix(mix(0.04, 0.11, (1.0 - ripple_fade) * 0.55 + (n_a.y * 0.5 + 0.5) * 0.45), 0.45, foam_mask);
		METALLIC = 0.04;
		SPECULAR = 0.85;
	}
}
