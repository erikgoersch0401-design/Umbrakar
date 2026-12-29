shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, specular_schlick_ggx;

uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler2D tex_water_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_normal_a : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_normal_b : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

uniform vec3 u_shallow_color : source_color = vec3(0.05, 0.34, 0.36);
uniform vec3 u_deep_color : source_color = vec3(0.012, 0.058, 0.132);
uniform vec3 u_sky_reflect : source_color = vec3(0.45, 0.66, 0.84);
uniform vec3 u_sky_horizon : source_color = vec3(0.68, 0.80, 0.92);
uniform vec3 u_aerial_color : source_color = vec3(0.44, 0.60, 0.77);
uniform vec3 u_sun_dir = vec3(0.3, 0.6, -0.7);
uniform float u_dusk_factor = 0.0;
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
varying vec2 v_flow;
varying float v_flow_strength;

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
	float flow_ok = step(0.01, COLOR.g) * step(COLOR.g, 0.99) * step(0.01, COLOR.b) * step(COLOR.b, 0.99) * step(COLOR.a, 0.98) * (1.0 - u_is_distant);
	v_flow = ((COLOR.gb - vec2(0.5)) / 0.45) * flow_ok;
	v_flow_strength = clamp(COLOR.a, 0.0, 0.95) * flow_ok;
	float amp = mix(0.012, 0.046, clamp(u_wind_strength, 0.0, 1.0)) * (1.0 - u_is_distant * 0.5) * smoothstep(0.0, 0.65, v_depth);
	float w1 = sin(v_world_pos.x * 0.24 + u_anim_time * 1.05) * cos(v_world_pos.z * 0.21 + u_anim_time * 0.84);
	float w2 = sin((v_world_pos.x * 0.15 - v_world_pos.z * 0.28) + u_anim_time * 1.32);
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

	float wind_t = mix(0.65, 1.40, clamp(u_wind_strength, 0.0, 1.0));
	float flow_s = clamp(v_flow_strength, 0.0, 1.0);
	// Nahtloser 2-Phasen-Flow-Map-Versatz (kein Weltkoordinaten-Skalarprodukt -> 0 Zickzack-Naehte!)
	float fp0 = fract(u_anim_time * 0.24);
	float fp1 = fract(fp0 + 0.5);
	float f_blend = abs(2.0 * fp0 - 1.0);
	vec2 f_off0 = v_flow * (fp0 * 1.15 * flow_s);
	vec2 f_off1 = v_flow * (fp1 * 1.15 * flow_s);

	// Zwei harmonisch gegenlaeufige Wellenmuster + organische Flussstroemung (Ziel 02, 03)
	vec2 base_uv_a = v_world_pos.xz * 0.032 + vec2(u_anim_time * 0.013, u_anim_time * 0.008) * wind_t;
	vec2 base_uv_b = v_world_pos.xz * 0.056 + vec2(-u_anim_time * 0.010, u_anim_time * 0.015) * wind_t;
	vec3 n_a0 = texture(tex_normal_a, base_uv_a - f_off0).rgb * 2.0 - 1.0;
	vec3 n_b0 = texture(tex_normal_b, base_uv_b - f_off0 * 1.35).rgb * 2.0 - 1.0;
	vec3 n_a = n_a0;
	vec3 n_b = n_b0;
	if (flow_s > 0.04) {
		vec3 n_a1 = texture(tex_normal_a, base_uv_a - f_off1).rgb * 2.0 - 1.0;
		vec3 n_b1 = texture(tex_normal_b, base_uv_b - f_off1 * 1.35).rgb * 2.0 - 1.0;
		n_a = mix(n_a0, n_a1, f_blend);
		n_b = mix(n_b0, n_b1, f_blend);
	}
	vec3 n_blend = normalize(vec3((n_a.x + n_b.x) * 0.50, (n_a.y + n_b.y) * 0.50, 1.0));

	vec2 uv_alb_a = v_world_pos.xz * 0.024 + vec2(u_anim_time * 0.008, u_anim_time * 0.005) * wind_t - f_off0 * 0.7 + n_b.xy * 0.014;
	vec2 uv_alb_b = v_world_pos.xz * 0.044 + vec2(-u_anim_time * 0.007, u_anim_time * 0.009) * wind_t - f_off1 * 0.7 + n_a.xy * 0.012;
	vec3 alb_tex = mix(texture(tex_water_albedo, uv_alb_a).rgb, texture(tex_water_albedo, uv_alb_b).rgb, 0.45);

	// Anti-Moire Distanz-Roughness-AA + direkte Welt-Normal-Stoerung (identisch zu hollow_water_distant!)
	float cam_dist = length(VERTEX);
	float ripple_fade = 1.0 - smoothstep(55.0, 320.0, cam_dist);
	float n_amp = mix(0.08, 0.28 + flow_s * 0.08, ripple_fade);
	vec3 wave_n_w = normalize(vec3(n_blend.x * n_amp, 1.0, n_blend.y * n_amp));
	if (FRONT_FACING) {
		NORMAL = normalize((VIEW_MATRIX * vec4(wave_n_w, 0.0)).xyz);
	}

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

	// Beer-Lambert Tiefenabstufung: klares durchsichtiges Flachwasser-Tuerkis -> tiefes Schieferblau (Ziel 02, 07)
	float depth_t = clamp(1.0 - exp(-eff_depth * 0.34), 0.0, 1.0);
	vec3 absorption = exp(-eff_depth * vec3(0.54, 0.17, 0.10));
	vec3 base_col = mix(u_shallow_color, u_deep_color, depth_t);
	vec3 water_col = mix(base_col, base_col * (0.74 + alb_tex * 0.84), 0.36);

	// Sanfte Sonnenlicht-Kaustik auf hellem Sand/Kieselboden im Flachwasser (< 4.0 m)
	if (u_is_distant < 0.5 && eff_depth < 4.0) {
		float caustic_mask = (1.0 - smoothstep(0.25, 4.0, eff_depth)) * smoothstep(0.04, 0.38, eff_depth);
		float caustic_wave = smoothstep(0.46, 0.90, 0.5 + 0.5 * (n_a.x * n_b.y + n_b.x * n_a.y) * 2.6);
		water_col += vec3(0.07, 0.20, 0.22) * caustic_mask * caustic_wave * 0.44;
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
		float fresnel = 0.02 + 0.98 * pow(1.0 - ndv, 4.4);

		// Klare Screen-Space-Brechung im Flachwasser: Kiesel und Sandboden bleiben gestochen sichtbar (Ziel 02, 03, 07)
		if (u_is_distant < 0.5 && eff_depth < 6.5 && cam_dist < 195.0) {
			vec2 refr_off = n_blend.xy * clamp(eff_depth * 0.0072, 0.0, 0.015) * ripple_fade;
			vec2 refr_uv = clamp(SCREEN_UV + refr_off, vec2(0.002), vec2(0.998));
			float refr_depth = _linear_scene_depth(refr_uv, -VERTEX.z, INV_PROJECTION_MATRIX);
			if (refr_depth < 0.02) {
				refr_uv = SCREEN_UV;
			}
			vec3 under_col = texture(screen_tex, refr_uv).rgb;
			vec3 refracted = under_col * absorption + base_col * (vec3(1.0) - absorption) * 0.78;
			float refr_w = (1.0 - smoothstep(0.65, 5.8, eff_depth)) * (1.0 - smoothstep(115.0, 195.0, cam_dist)) * 0.88;
			water_col = mix(water_col, refracted, refr_w);
		}

		// Ruhiger physikalischer Schlick-Fresnel (abgestimmt auf GGX-IBL -> kein ausgewaschener Himmelsspiegel!)
		vec3 refl_tint = mix(u_sky_reflect * 0.82, mix(u_sky_reflect, vec3(1.0, 0.68, 0.42), 0.42), u_dusk_factor);
		water_col = mix(water_col, refl_tint, clamp(0.02 + fresnel * 0.46, 0.0, 0.50));

		// Dezenter Sonnen-Glanzpfad auf den Wellen (Gold am Abend, Silber am Mittag)
		vec3 world_view = normalize(CAMERA_POSITION_WORLD - v_world_pos);
		vec3 sun_h = normalize(normalize(u_sun_dir) + world_view);
		float sun_spec = pow(max(dot(wave_n_w, sun_h), 0.0), mix(130.0, 62.0, u_dusk_factor)) * smoothstep(0.02, 0.25, u_sun_dir.y);
		vec3 spec_col = mix(vec3(0.95, 0.98, 1.0), vec3(1.0, 0.70, 0.38), u_dusk_factor);
		water_col += spec_col * sun_spec * mix(0.28, 0.56, u_dusk_factor) * (0.35 + 0.65 * ripple_fade);

		// Feine schaumige Uferkante + organische Flussstroemungs-Schaumfaden aus Flow-Map-Normalen (0 Zickzack!)
		float foam_mask = 0.0;
		if (u_is_distant < 0.5 && eff_depth < 0.72) {
			float shore_band = smoothstep(0.008, 0.06, eff_depth) * (1.0 - smoothstep(0.18, 0.54, eff_depth));
			float wave_a = sin(v_world_pos.x * 1.05 + v_world_pos.z * 0.78 - u_anim_time * 1.45 + n_a.x * 2.0) * 0.5 + 0.5;
			float wave_b = sin(v_world_pos.z * 1.32 - v_world_pos.x * 0.86 + u_anim_time * 1.10 + n_b.y * 2.1) * 0.5 + 0.5;
			float foam_noise = mix(wave_a, wave_b, 0.5) * 0.68 + (n_a.x * 0.5 + 0.5) * 0.32;
			foam_mask = shore_band * smoothstep(0.46, 0.80, foam_noise) * 0.68 * (0.40 + 0.60 * ripple_fade);
		}
		if (u_is_distant < 0.5 && flow_s > 0.08 && cam_dist < 160.0) {
			// Sanfte organische Stroemungsschaum-Wirbel an Untiefen & Wellenkaemmen (komplett nahtfrei)
			float crest_n = clamp(0.5 + (n_a.x * 0.55 + n_b.y * 0.45) * 1.15, 0.0, 1.0);
			float rapids = smoothstep(0.74, 0.94, crest_n) * (0.35 + 0.65 * (1.0 - smoothstep(0.4, 2.8, eff_depth)));
			float wake = (1.0 - smoothstep(0.12, 0.95, eff_depth)) * smoothstep(0.46, 0.82, crest_n) * 0.55;
			foam_mask = clamp(foam_mask + (rapids * 0.34 + wake * 0.48) * flow_s * ripple_fade, 0.0, 0.84);
		}
		if (foam_mask > 0.005) {
			vec3 foam_col = mix(vec3(0.88, 0.93, 0.96), vec3(0.95, 0.84, 0.76), u_dusk_factor * 0.45);
			water_col = mix(water_col, foam_col, foam_mask);
		}

		// Nahtlose Luftperspektive ab 420 m (identisch zu hollow_terrain & hollow_water_distant)
		if (cam_dist > 420.0) {
			float haze_t = smoothstep(420.0, 2280.0, cam_dist);
			vec3 haze_col = mix(u_aerial_color, u_sky_horizon, smoothstep(950.0, 2320.0, cam_dist) * 0.65);
			water_col = mix(water_col, haze_col, clamp(haze_t * 0.66, 0.0, 0.74));
		}

		float shore_alpha = smoothstep(0.0, 0.22, eff_depth);
		float local_alpha = mix(0.60, 0.94, depth_t) * mix(0.58, 1.0, shore_alpha);
		float horizon_fade = mix(1.0, 1.0 - smoothstep(780.0, 1180.0, cam_dist), u_is_distant);
		float min_local_a = (v_depth > 0.02) ? 0.40 : 0.18;

		ALBEDO = water_col;
		EMISSION = mix(u_shallow_color, u_deep_color, depth_t * 0.65) * u_emissive_boost;
		ALPHA = mix(clamp(local_alpha + fresnel * 0.24 * shore_alpha + foam_mask * 0.24, min_local_a, 0.96), 0.93 * distant_fade * horizon_fade, u_is_distant);
		ROUGHNESS = mix(mix(0.06, 0.16, (1.0 - ripple_fade) * 0.75 + (n_a.y * 0.5 + 0.5) * 0.25), 0.48, foam_mask);
		METALLIC = 0.02;
		SPECULAR = 0.62;
	}
}
