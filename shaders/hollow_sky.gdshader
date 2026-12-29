shader_type sky;

uniform vec3 u_sky_top : source_color = vec3(0.12, 0.36, 0.64);
uniform vec3 u_sky_horizon : source_color = vec3(0.55, 0.71, 0.85);
uniform vec3 u_ground_horizon : source_color = vec3(0.42, 0.54, 0.64);
uniform vec3 u_ground_bottom : source_color = vec3(0.09, 0.17, 0.22);
uniform vec3 u_sun_dir = vec3(0.3, 0.6, -0.7);
uniform vec3 u_moon_dir = vec3(-0.3, 0.5, 0.7);
uniform float u_cloud_density = 0.32;
uniform vec3 u_cloud_color : source_color = vec3(0.95, 0.96, 0.98);
uniform float u_day_factor = 1.0;
uniform float u_dusk_factor = 0.0;

uniform sampler2D u_cloud_fair_tex : source_color, filter_linear_mipmap, repeat_enable, hint_default_black;
uniform sampler2D u_cloud_normal_tex : source_color, filter_linear_mipmap, repeat_enable, hint_default_black;
uniform sampler2D u_cloud_storm_tex : source_color, filter_linear_mipmap, repeat_enable, hint_default_black;
uniform sampler2D u_sun_tex : source_color, filter_linear_mipmap, repeat_disable, hint_default_black;
uniform sampler2D u_moon_tex : source_color, filter_linear_mipmap, repeat_disable, hint_default_black;
uniform sampler2D u_star_tex : source_color, filter_linear_mipmap, repeat_enable, hint_default_black;

uniform float u_fair_weight = 1.0;
uniform float u_normal_weight = 0.0;
uniform float u_storm_weight = 0.0;
uniform float u_cloud_speed = 1.0;
uniform float u_star_intensity = 0.0;
uniform float u_sky_time_angle = 0.0;
uniform float u_lightning_flash = 0.0;
uniform float u_anim_time = 0.0;

void _basis_from_dir(vec3 d, out vec3 right_v, out vec3 up_v) {
	vec3 ref_up = abs(d.y) > 0.96 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 1.0, 0.0);
	right_v = normalize(cross(ref_up, d));
	up_v = normalize(cross(d, right_v));
}

float _hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	vec3 sun_d = normalize(u_sun_dir);
	vec3 moon_d = normalize(u_moon_dir);

	// 1. Dreistufiger alpiner Himmelsverlauf: tiefes Zenit-Azurit -> klares Mittelblau -> leuchtender Horizont
	// Bei Daemmerung (Ziel 13): warm-goldener Sonnenhorizont vs. tiefes kuehles Abendblau auf der Schattenseite
	float up_y = clamp(max(dir.y, 0.0), 0.0, 1.0);
	float h_zenith = pow(up_y, 0.46);
	float h_mid = smoothstep(0.0, 0.34, up_y);
	vec3 sky_mid = mix(u_sky_horizon, u_sky_top, 0.42);
	vec3 sky_col = mix(u_sky_horizon, mix(sky_mid, u_sky_top, h_zenith), h_mid);

	float sun_dot = max(dot(dir, sun_d), 0.0);
	float anti_sun = clamp(-dot(dir.xz, normalize(sun_d.xz + vec2(0.0001))), 0.0, 1.0);
	float hor_band = 1.0 - smoothstep(0.0, 0.52, up_y);
	float low_band = 1.0 - smoothstep(0.0, 0.24, up_y);

	// Goldener Sonnen-Horizontfaecher + kuehl-violettblauer Gegenhorizont bei Abendlicht (Ziel 13)
	float broad_glow = pow(sun_dot, 3.0) * hor_band;
	float tight_glow = pow(sun_dot, 12.0) * low_band;
	float clear_sky_m = 1.0 - u_storm_weight * 0.78;
	vec3 dusk_amber = vec3(1.00, 0.52, 0.18) * broad_glow * (u_dusk_factor * 0.78 + u_day_factor * 0.10);
	vec3 dusk_core = vec3(1.00, 0.76, 0.44) * tight_glow * (u_dusk_factor * 0.65 + u_day_factor * 0.14);
	sky_col += (dusk_amber + dusk_core) * clear_sky_m;
	// Schattenseite des Abendhimmels bleibt tiefes alpines Kobalt/Indigo fuer satte blaue Talschatten
	vec3 dusk_anti_tint = vec3(0.16, 0.25, 0.46);
	sky_col = mix(sky_col, dusk_anti_tint, anti_sun * hor_band * u_dusk_factor * 0.48 * clear_sky_m);
	// Kontrastreiche Schiefer-Regendecke statt flachem weissem Nebelbrei (Ziel 11)
	vec3 storm_canopy = mix(vec3(0.24, 0.29, 0.36), vec3(0.11, 0.14, 0.19), h_zenith) * (0.28 + 0.72 * u_day_factor);
	sky_col = mix(sky_col, storm_canopy, u_storm_weight * 0.52);

	// 2. Dynamischer Sternenhimmel & Milchstraße (rotiert mit der Tageszeit, ohne Pixel-Kacheln)
	if (u_star_intensity > 0.01 && dir.y > 0.01) {
		float ca = cos(u_sky_time_angle);
		float sa = sin(u_sky_time_angle);
		vec3 rdir = vec3(dir.x * ca - dir.z * sa, dir.y, dir.x * sa + dir.z * ca);
		vec2 star_uv = vec2(atan(rdir.z, rdir.x) / TAU + 0.5, acos(clamp(rdir.y, -1.0, 1.0)) / PI);
		vec3 star_s = texture(u_star_tex, star_uv).rgb;
		float star_luma = dot(star_s, vec3(0.299, 0.587, 0.114));
		float spark_mask = smoothstep(0.55, 0.92, star_luma);
		float twinkle = 1.0 - spark_mask * (0.14 + 0.14 * sin(u_anim_time * 2.4 + star_uv.x * 260.0 + star_uv.y * 180.0));
		vec3 star_graded = pow(max(star_s, vec3(0.0)), vec3(1.28)) * 0.72;
		float s_fade = smoothstep(0.02, 0.24, dir.y);
		sky_col += star_graded * u_star_intensity * twinkle * s_fade;
	}

	// 3. Texturierte Sonne mit Korona & weichem atmosphärischen Mie-Halo
	float sun_vis = smoothstep(-0.04, 0.05, dir.y) * smoothstep(-0.08, 0.08, sun_d.y);
	if (sun_vis > 0.002) {
		float halo_mie = pow(sun_dot, 16.0) * 0.26 + pow(sun_dot, 120.0) * 0.42;
		vec3 sun_tint = mix(vec3(1.0, 0.62, 0.30), vec3(1.0, 0.96, 0.88), clamp(u_day_factor * (1.0 - u_dusk_factor * 0.72), 0.0, 1.0));
		sky_col += sun_tint * halo_mie * sun_vis * (1.0 - u_storm_weight * 0.82);
		if (sun_dot > 0.90) {
			vec3 s_r, s_u;
			_basis_from_dir(sun_d, s_r, s_u);
			float s_ang = mix(0.112, 0.148, u_dusk_factor);
			vec2 s_uv = vec2(dot(dir, s_r), -dot(dir, s_u)) / (s_ang * 2.0) + 0.5;
			if (s_uv.x > 0.01 && s_uv.x < 0.99 && s_uv.y > 0.01 && s_uv.y < 0.99) {
				vec4 sun_t = texture(u_sun_tex, s_uv);
				vec3 disc_col = sun_t.rgb * sun_tint * 1.85;
				sky_col = mix(sky_col, sky_col + disc_col, sun_t.a * sun_vis * (1.0 - u_storm_weight * 0.75));
			}
		}
	}

	// 4. Texturierter Vollmond mit Kratern & silberblauem Halo
	float moon_dot = max(dot(dir, moon_d), 0.0);
	float moon_vis = smoothstep(-0.02, 0.06, dir.y) * smoothstep(-0.06, 0.10, moon_d.y) * mix(1.0, 0.22, u_day_factor);
	if (moon_vis > 0.002) {
		float moon_halo = pow(moon_dot, 140.0) * 0.24;
		sky_col += vec3(0.68, 0.80, 0.96) * moon_halo * moon_vis * (1.0 - u_storm_weight * 0.78);
		if (moon_dot > 0.96) {
			vec3 m_r, m_u;
			_basis_from_dir(moon_d, m_r, m_u);
			float m_ang = 0.058;
			vec2 m_uv = vec2(dot(dir, m_r), -dot(dir, m_u)) / (m_ang * 2.0) + 0.5;
			if (m_uv.x > 0.005 && m_uv.x < 0.995 && m_uv.y > 0.005 && m_uv.y < 0.995) {
				vec4 moon_t = texture(u_moon_tex, m_uv);
				vec3 m_col = moon_t.rgb * mix(vec3(0.92, 0.96, 1.04), vec3(0.82, 0.89, 0.98), u_day_factor * 0.5) * 1.18;
				sky_col = mix(sky_col, m_col, moon_t.a * moon_vis);
			}
		}
	}

	// 5. Dynamische 3-Typen-Wolkentexturen (Schönwetter / Normal / Gewitter) mit 2 Parallax-Schichten
	if (dir.y > 0.015) {
		float drift_t = u_anim_time * 0.0042 * max(0.15, u_cloud_speed);
		vec2 dome_uv = dir.xz / (dir.y + 0.26);
		vec2 uv_main = dome_uv * 0.34 + vec2(drift_t, drift_t * 0.44);
		vec2 uv_det = dome_uv * 0.58 + vec2(-drift_t * 0.58 + 0.37, drift_t * 0.82 - 0.19);

		vec4 fair_m = texture(u_cloud_fair_tex, uv_main);
		vec4 fair_d = texture(u_cloud_fair_tex, uv_det);
		vec4 fair_c = mix(fair_m, fair_d, 0.26);

		vec4 norm_m = texture(u_cloud_normal_tex, uv_main * 0.90);
		vec4 norm_d = texture(u_cloud_normal_tex, uv_det * 0.86);
		vec4 norm_c = mix(norm_m, norm_d, 0.30);

		vec4 strm_m = texture(u_cloud_storm_tex, uv_main * 0.80);
		vec4 strm_d = texture(u_cloud_storm_tex, uv_det * 0.76);
		vec4 strm_c = mix(strm_m, strm_d, 0.34);

		float w_sum = max(u_fair_weight + u_normal_weight + u_storm_weight, 0.0001);
		float wf = u_fair_weight / w_sum;
		float wn = u_normal_weight / w_sum;
		float ws = u_storm_weight / w_sum;

		vec3 c_rgb = fair_c.rgb * wf + norm_c.rgb * wn + strm_c.rgb * ws;
		float c_a = fair_c.a * wf + norm_c.a * wn + strm_c.a * ws;

		// Dichte steuert Sichtbarkeit ohne harte Abschneide-Kanten
		float dens_scale = mix(0.68, 1.32, clamp(u_cloud_density, 0.0, 1.0));
		float cloud_alpha = clamp(c_a * dens_scale, 0.0, 0.98);
		cloud_alpha *= smoothstep(0.015, 0.20, dir.y);

		// Plastische Wolken-Beleuchtung: helle Cumulus-Kappen, blaugraue Unterseiten am Tag,
		// golden-rosefarbene Unterseiten bei Abendsonne (Ziel 12 & Ziel 13)
		float c_luma = clamp(dot(c_rgb, vec3(0.30, 0.59, 0.11)), 0.0, 1.0);
		float cloud_top = smoothstep(0.38, 0.88, c_luma);
		float sun_rim = pow(sun_dot, 5.0) * smoothstep(-0.12, 0.22, sun_d.y);
		float moon_rim = pow(moon_dot, 10.0) * smoothstep(-0.08, 0.20, moon_d.y) * (1.0 - u_day_factor);

		vec3 day_shadow = mix(vec3(0.62, 0.72, 0.86), vec3(0.28, 0.34, 0.44), ws);
		vec3 day_lit = mix(u_cloud_color, vec3(0.56, 0.62, 0.70), ws * 0.75);
		vec3 dusk_shadow = vec3(0.32, 0.30, 0.46);
		vec3 dusk_lit = vec3(1.00, 0.68, 0.42);
		vec3 cloud_day_col = mix(day_shadow, day_lit, cloud_top);
		vec3 cloud_dusk_col = mix(dusk_shadow, dusk_lit, clamp(cloud_top * 0.75 + sun_dot * 0.55, 0.0, 1.0));
		vec3 active_day = mix(cloud_day_col, cloud_dusk_col, u_dusk_factor * 0.80);
		vec3 night_tint = vec3(0.12, 0.18, 0.28) * (0.55 + 0.45 * cloud_top);
		vec3 lit_cloud = mix(night_tint, active_day, u_day_factor);

		// Goldener / silberner Sonnenrand an der Wolkenkante
		vec3 rim_col = mix(vec3(1.0, 0.94, 0.82), vec3(1.0, 0.62, 0.32), u_dusk_factor);
		lit_cloud += rim_col * sun_rim * (0.28 + u_dusk_factor * 0.52) * (1.0 - ws * 0.65);
		lit_cloud += vec3(0.56, 0.70, 0.90) * moon_rim * 0.24 * (1.0 - ws * 0.55);

		// Internes Gewitter-Wetterleuchten in dichten Sturmwolken
		if (u_lightning_flash > 0.01) {
			float bolt_pocket = smoothstep(0.32, 0.78, strm_m.r) * (0.35 + 0.65 * ws);
			lit_cloud += vec3(0.68, 0.80, 1.0) * u_lightning_flash * bolt_pocket * 1.35;
		}

		sky_col = mix(sky_col, lit_cloud, cloud_alpha * mix(0.68, 0.95, max(u_day_factor, ws * 0.84)));
	}

	float gh = pow(clamp(max(-dir.y, 0.0), 0.0, 1.0), 0.55);
	vec3 ground_col = mix(u_sky_horizon, u_ground_bottom, gh * 0.88);
	float horizon_blend = smoothstep(-0.08, 0.02, dir.y);
	COLOR = mix(ground_col, sky_col, horizon_blend);
}
