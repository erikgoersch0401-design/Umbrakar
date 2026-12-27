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

	// 1. Himmel-Farbverlauf + warmes Horizon-Glühen in Sonnenrichtung
	float h = pow(clamp(max(dir.y, 0.0), 0.0, 1.0), 0.50);
	vec3 sky_col = mix(u_sky_horizon, u_sky_top, h);
	float sun_dot = max(dot(dir, sun_d), 0.0);
	float horizon_glow = pow(sun_dot, 5.0) * (1.0 - smoothstep(0.0, 0.55, max(dir.y, 0.0)));
	sky_col += vec3(1.0, 0.56, 0.24) * horizon_glow * clamp(u_dusk_factor * 0.72 + u_day_factor * 0.14, 0.0, 0.85) * (1.0 - u_storm_weight * 0.75);
	sky_col = max(sky_col, vec3(0.07, 0.09, 0.13) * u_storm_weight * u_day_factor);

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
		float halo_mie = pow(sun_dot, 18.0) * 0.24 + pow(sun_dot, 140.0) * 0.36;
		vec3 sun_tint = mix(vec3(1.0, 0.68, 0.38), vec3(1.0, 0.96, 0.88), clamp(u_day_factor * (1.0 - u_dusk_factor * 0.65), 0.0, 1.0));
		sky_col += sun_tint * halo_mie * sun_vis * (1.0 - u_storm_weight * 0.78);
		if (sun_dot > 0.90) {
			vec3 s_r, s_u;
			_basis_from_dir(sun_d, s_r, s_u);
			float s_ang = mix(0.115, 0.145, u_dusk_factor);
			vec2 s_uv = vec2(dot(dir, s_r), -dot(dir, s_u)) / (s_ang * 2.0) + 0.5;
			if (s_uv.x > 0.01 && s_uv.x < 0.99 && s_uv.y > 0.01 && s_uv.y < 0.99) {
				vec4 sun_t = texture(u_sun_tex, s_uv);
				vec3 disc_col = sun_t.rgb * sun_tint * 1.75;
				sky_col = mix(sky_col, sky_col + disc_col, sun_t.a * sun_vis * (1.0 - u_storm_weight * 0.72));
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
		float drift_t = u_anim_time * 0.0045 * max(0.15, u_cloud_speed);
		vec2 dome_uv = dir.xz / (dir.y + 0.24);
		vec2 uv_main = dome_uv * 0.38 + vec2(drift_t, drift_t * 0.48);
		vec2 uv_det = dome_uv * 0.64 + vec2(-drift_t * 0.62 + 0.37, drift_t * 0.88 - 0.19);

		vec4 fair_m = texture(u_cloud_fair_tex, uv_main);
		vec4 fair_d = texture(u_cloud_fair_tex, uv_det);
		vec4 fair_c = mix(fair_m, fair_d, 0.28);

		vec4 norm_m = texture(u_cloud_normal_tex, uv_main * 0.92);
		vec4 norm_d = texture(u_cloud_normal_tex, uv_det * 0.88);
		vec4 norm_c = mix(norm_m, norm_d, 0.32);

		vec4 strm_m = texture(u_cloud_storm_tex, uv_main * 0.82);
		vec4 strm_d = texture(u_cloud_storm_tex, uv_det * 0.78);
		vec4 strm_c = mix(strm_m, strm_d, 0.36);

		float w_sum = max(u_fair_weight + u_normal_weight + u_storm_weight, 0.0001);
		float wf = u_fair_weight / w_sum;
		float wn = u_normal_weight / w_sum;
		float ws = u_storm_weight / w_sum;

		vec3 c_rgb = fair_c.rgb * wf + norm_c.rgb * wn + strm_c.rgb * ws;
		float c_a = fair_c.a * wf + norm_c.a * wn + strm_c.a * ws;

		// Dichte steuert Sichtbarkeit ohne harte Abschneide-Kanten
		float dens_scale = mix(0.68, 1.32, clamp(u_cloud_density, 0.0, 1.0));
		float cloud_alpha = clamp(c_a * dens_scale, 0.0, 0.98);
		cloud_alpha *= smoothstep(0.015, 0.22, dir.y);

		// Richtungsabhängige Beleuchtung: Silber-Rand zur Sonne, Gold bei Dämmerung, Mondlicht bei Nacht
		float sun_rim = pow(sun_dot, 6.0) * smoothstep(-0.12, 0.20, sun_d.y);
		float moon_rim = pow(moon_dot, 10.0) * smoothstep(-0.08, 0.20, moon_d.y) * (1.0 - u_day_factor);
		vec3 day_tint = mix(vec3(1.0, 0.76, 0.56), u_cloud_color, clamp(1.0 - u_dusk_factor * 0.65, 0.0, 1.0));
		vec3 night_tint = vec3(0.14, 0.20, 0.30);
		vec3 env_tint = mix(night_tint, day_tint, u_day_factor);
		vec3 lit_cloud = c_rgb * env_tint * mix(1.0, 0.72, ws) + vec3(0.06, 0.08, 0.11) * ws * u_day_factor;
		lit_cloud += vec3(1.0, 0.88, 0.68) * sun_rim * (0.28 + u_dusk_factor * 0.36) * (1.0 - ws * 0.62);
		lit_cloud += vec3(0.56, 0.70, 0.90) * moon_rim * 0.24 * (1.0 - ws * 0.55);

		// Internes Gewitter-Wetterleuchten in dichten Sturmwolken
		if (u_lightning_flash > 0.01) {
			float bolt_pocket = smoothstep(0.32, 0.78, strm_m.r) * (0.35 + 0.65 * ws);
			lit_cloud += vec3(0.68, 0.80, 1.0) * u_lightning_flash * bolt_pocket * 1.35;
		}

		sky_col = mix(sky_col, lit_cloud, cloud_alpha * mix(0.66, 0.94, max(u_day_factor, ws * 0.82)));
	}

	float gh = pow(clamp(max(-dir.y, 0.0), 0.0, 1.0), 0.55);
	vec3 ground_col = mix(u_sky_horizon, u_ground_bottom, gh * 0.88);
	float horizon_blend = smoothstep(-0.08, 0.02, dir.y);
	COLOR = mix(ground_col, sky_col, horizon_blend);
}
