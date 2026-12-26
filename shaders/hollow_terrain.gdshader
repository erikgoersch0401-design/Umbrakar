shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D tex_grass : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_grass_nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_earth : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_earth_nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_sand : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_sand_nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_rock : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_rock_nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_snow : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_snow_nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

uniform float u_water_level = 64.0;
uniform float u_snow_line = 108.0;
uniform float u_rain_wetness = 0.0;
uniform float u_triplanar_scale = 0.16;
uniform float u_is_distant_terrain = 0.0;
uniform sampler2D u_loaded_chunk_mask : filter_nearest, repeat_disable;
uniform vec2 u_mask_origin_chunk = vec2(0.0, 0.0);
uniform float u_mask_size = 128.0;
uniform vec2 u_distant_center = vec2(0.0, 0.0);
uniform float u_distant_max_radius = 1140.0;

varying vec3 v_world_pos;
varying vec3 v_world_norm;
varying vec3 v_vcol;
varying vec2 v_bio1; // x=glimmer, y=futuro
varying vec2 v_bio2; // x=crystal_shore, y=ash_forest (>0) / dwarf_forest (<0)
varying float v_sand_m;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

vec2 hash22(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.xx + p3.yz) * p3.zy);
}

vec2 voronoi_web(vec2 p) {
	vec2 n = floor(p);
	vec2 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 o = hash22(n + g);
			o = 0.18 + 0.64 * o;
			vec2 r = g + o - f;
			float d = dot(r, r);
			if (d < d1) {
				d2 = d1;
				d1 = d;
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	float s1 = sqrt(d1);
	float s2 = sqrt(d2);
	return vec2(s2 - s1, s1);
}

vec3 sample_triplanar_smart(sampler2D tex, vec3 wp, vec3 w_blend, float scale) {
	if (w_blend.y > 0.88) {
		return texture(tex, wp.xz * scale).rgb;
	}
	vec3 acc = vec3(0.0);
	float w_sum = 0.0;
	if (w_blend.x > 0.06) {
		acc += texture(tex, wp.zy * scale).rgb * w_blend.x;
		w_sum += w_blend.x;
	}
	if (w_blend.y > 0.06) {
		acc += texture(tex, wp.xz * scale).rgb * w_blend.y;
		w_sum += w_blend.y;
	}
	if (w_blend.z > 0.06) {
		acc += texture(tex, wp.xy * scale).rgb * w_blend.z;
		w_sum += w_blend.z;
	}
	return acc / max(w_sum, 0.0001);
}

vec3 sample_triplanar_dual_smart(sampler2D tex, vec3 wp, vec3 w_blend, float scale_near, float scale_macro, float macro_mix, bool far_mode) {
	if (far_mode) {
		return sample_triplanar_smart(tex, wp, w_blend, scale_macro);
	}
	vec3 near_s = sample_triplanar_smart(tex, wp, w_blend, scale_near);
	vec3 far_s = sample_triplanar_smart(tex, wp, w_blend, scale_macro);
	return mix(near_s, far_s, macro_mix);
}

float _chunk_loaded_at(vec2 wxz) {
	vec2 c_coord = floor(wxz / 16.0);
	vec2 m_uv = (c_coord - u_mask_origin_chunk + 0.5) / max(u_mask_size, 1.0);
	if (m_uv.x < 0.0 || m_uv.x > 1.0 || m_uv.y < 0.0 || m_uv.y > 1.0) {
		return 0.0;
	}
	return texture(u_loaded_chunk_mask, m_uv).r;
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_norm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_vcol = COLOR.rgb;
	v_bio1 = UV;
	v_bio2 = UV2;
	v_sand_m = clamp(COLOR.a, 0.0, 1.0);
}

void fragment() {
	vec3 wp = v_world_pos;
	if (u_is_distant_terrain > 0.5) {
		if (!FRONT_FACING) {
			discard;
		}
		float d_xz = length(wp.xz - u_distant_center);
		if (d_xz > u_distant_max_radius) {
			discard;
		}
		float l0 = _chunk_loaded_at(wp.xz + vec2(-2.0, -2.0));
		float l1 = _chunk_loaded_at(wp.xz + vec2(2.0, -2.0));
		float l2 = _chunk_loaded_at(wp.xz + vec2(-2.0, 2.0));
		float l3 = _chunk_loaded_at(wp.xz + vec2(2.0, 2.0));
		if (min(min(l0, l1), min(l2, l3)) > 0.5) {
			discard;
		}
	}
	vec3 wn = normalize(v_world_norm);
	float slope = clamp(wn.y, -1.0, 1.0);
	float cam_dist = length(wp - CAMERA_POSITION_WORLD);
	bool far_tex = (u_is_distant_terrain > 0.5) || (cam_dist > 90.0);
	bool skip_normals = (u_is_distant_terrain > 0.5) || (cam_dist > 85.0);

	// Scharfe, weiche Triplanar-Gewichte -> kein UV-Strecken an steilen Klippen
	vec3 blend = pow(abs(wn), vec3(4.5));
	blend /= max(blend.x + blend.y + blend.z, 0.0001);

	float n_macro = vnoise2(wp.xz * 0.028) * 0.65 + vnoise2(wp.xz * 0.088) * 0.35;
	float n_patch = vnoise2(wp.xz * 0.13 + vec2(17.3, -9.1));
	float n_fine = vnoise2(wp.xz * 0.38 + vec2(-11.4, 23.7));
	float n_micro = vnoise2(wp.xz * 1.15 + wp.y * 0.45);
	float strata = sin(wp.y * 0.92 + n_macro * 4.6 + n_fine * 1.4) * 0.5 + 0.5;
	float macro_mix = smoothstep(0.24, 0.80, n_macro) * 0.44;
	float high_cliff_m = smoothstep(u_water_level + 18.0, u_water_level + 36.0, wp.y) * (1.0 - smoothstep(0.46, 0.72, slope));

	// Alle Masken ZUERST berechnen, damit ungenutzte PBR-Schichten per Branch-Skip 0 Texture-Taps kosten!
	float cave_mask = clamp(v_vcol.r, 0.0, 1.0);
	float carved_mask = clamp(v_vcol.b, 0.0, 1.0);

	float w_glimmer = clamp(v_bio1.x, 0.0, 1.0) * (1.0 - cave_mask);
	float w_futuro = clamp(v_bio1.y, 0.0, 1.0) * (1.0 - cave_mask);
	float w_crystal = clamp(v_bio2.x, 0.0, 1.0) * (1.0 - cave_mask);
	float w_ash = clamp(v_bio2.y, 0.0, 1.0) * (1.0 - cave_mask);
	float w_dwarf = clamp(-v_bio2.y, 0.0, 1.0) * (1.0 - cave_mask);
	float w_sand_m = clamp(v_sand_m, 0.0, 1.0) * (1.0 - cave_mask);

	float earth_mask = smoothstep(0.38, 0.72, slope + (n_patch - 0.5) * 0.16 + (n_fine - 0.5) * 0.08) * (1.0 - smoothstep(u_snow_line - 14.0, u_snow_line + 14.0, wp.y));
	earth_mask *= (1.0 - cave_mask * 0.92);

	float grass_mask = smoothstep(0.56, 0.84, slope + (n_macro - 0.5) * 0.12 + (n_fine - 0.5) * 0.08) * smoothstep(u_water_level + 1.0, u_water_level + 4.0, wp.y + n_patch * 1.9);
	grass_mask *= (1.0 - smoothstep(u_snow_line - 18.0, u_snow_line + 4.0, wp.y + n_macro * 10.0));
	grass_mask *= (1.0 - cave_mask * 0.95);

	float sand_height = 1.0 - smoothstep(u_water_level + 0.1, u_water_level + 3.2, wp.y + (n_macro - 0.5) * 1.8);
	float sand_slope = smoothstep(0.42, 0.82, slope);
	float sand_mask = sand_height * sand_slope * (1.0 - cave_mask * 0.9);
	float pebble_band = smoothstep(u_water_level + 0.8, u_water_level + 2.4, wp.y) * (1.0 - smoothstep(u_water_level + 2.4, u_water_level + 4.4, wp.y)) * sand_slope;
	float pebble_eff = pebble_band * 0.68 * (1.0 - cave_mask);

	float snow_mask = smoothstep(u_snow_line - 10.0, u_snow_line + 14.0, wp.y + (n_macro - 0.4) * 18.0);
	snow_mask *= smoothstep(0.40, 0.74, slope);
	snow_mask *= (1.0 - cave_mask);

	bool need_rock = (cave_mask > 0.01) || (grass_mask < 0.99 && sand_mask < 0.99 && snow_mask < 0.99) || (pebble_eff > 0.01) || (w_sand_m > 0.01);
	bool need_earth = (earth_mask > 0.01) || (pebble_eff > 0.01) || (carved_mask > 0.01);
	bool need_grass = (grass_mask > 0.01);
	bool need_sand = (sand_mask > 0.01) || (w_sand_m > 0.01);
	bool need_snow = (snow_mask > 0.01);

	vec3 flat_n = vec3(0.5, 0.5, 1.0);
	vec3 rock_col = vec3(0.32, 0.34, 0.36);
	vec3 rock_n = flat_n;
	if (need_rock) {
		rock_col = sample_triplanar_dual_smart(tex_rock, wp, blend, u_triplanar_scale * 0.78, u_triplanar_scale * 0.22, macro_mix, far_tex);
		if (!skip_normals) {
			rock_n = sample_triplanar_smart(tex_rock_nor, wp, blend, u_triplanar_scale * 0.78);
		}
		vec3 granite_dark = vec3(0.30, 0.32, 0.35);
		rock_col = mix(rock_col * mix(0.76, 1.08, n_patch * 0.6 + strata * 0.4), granite_dark, 0.34);
		rock_col *= mix(1.0, mix(0.62, 1.10, strata), high_cliff_m * 0.88);
		rock_col *= mix(0.86, 1.08, n_fine * 0.55 + n_micro * 0.45);
	}

	vec3 clay_tint = vec3(0.34, 0.24, 0.16);
	vec3 humus_tint = vec3(0.24, 0.19, 0.13);
	vec3 scree_tint = mix(rock_col * 0.82, clay_tint, 0.28);

	vec3 earth_col = clay_tint;
	vec3 earth_n = flat_n;
	if (need_earth) {
		earth_col = sample_triplanar_dual_smart(tex_earth, wp, blend, u_triplanar_scale * 1.18, u_triplanar_scale * 0.30, macro_mix, far_tex);
		if (!skip_normals) {
			earth_n = sample_triplanar_smart(tex_earth_nor, wp, blend, u_triplanar_scale * 1.18);
		}
		earth_col = mix(earth_col, clay_tint, smoothstep(0.30, 0.78, n_macro) * 0.32);
		earth_col = mix(earth_col, humus_tint, smoothstep(0.48, 0.86, n_fine) * 0.38);
		earth_col *= mix(0.82, 1.10, n_micro);
	}

	vec3 grass_col = vec3(0.46, 0.62, 0.32);
	vec3 grass_n = flat_n;
	if (need_grass) {
		grass_col = sample_triplanar_dual_smart(tex_grass, wp, blend, u_triplanar_scale * 1.25, u_triplanar_scale * 0.28, macro_mix, far_tex);
		if (!skip_normals) {
			grass_n = sample_triplanar_smart(tex_grass_nor, wp, blend, u_triplanar_scale * 1.25);
		}
		vec3 grass_deep = vec3(0.46, 0.62, 0.32);
		vec3 grass_warm = vec3(0.68, 0.78, 0.44);
		vec3 grass_moss = vec3(0.38, 0.54, 0.28);
		grass_col *= mix(mix(grass_deep, grass_warm, n_macro), grass_moss, smoothstep(0.55, 0.88, n_fine) * 0.45);
		grass_col *= mix(0.84, 1.12, n_micro);
	}

	vec3 sand_col = vec3(0.82, 0.74, 0.56);
	vec3 sand_n = flat_n;
	if (need_sand) {
		sand_col = sample_triplanar_dual_smart(tex_sand, wp, blend, u_triplanar_scale * 1.42, u_triplanar_scale * 0.34, macro_mix, far_tex);
		if (!skip_normals) {
			sand_n = sample_triplanar_smart(tex_sand_nor, wp, blend, u_triplanar_scale * 1.42);
		}
	}

	vec3 snow_col = vec3(0.92, 0.94, 0.96);
	vec3 snow_n = flat_n;
	if (need_snow) {
		snow_col = sample_triplanar_dual_smart(tex_snow, wp, blend, u_triplanar_scale * 0.92, u_triplanar_scale * 0.24, macro_mix, far_tex);
		if (!skip_normals) {
			snow_n = sample_triplanar_smart(tex_snow_nor, wp, blend, u_triplanar_scale * 0.92);
		}
	}

	// Basis: echter zerkluefteter Fels mit weichem Geroell-Uebergang an mittleren Haengen
	vec3 col = mix(rock_col, scree_tint, smoothstep(0.30, 0.56, slope) * (1.0 - high_cliff_m * 0.65) * 0.58);
	vec3 norm_mix = rock_n;

	// Mittelsteile Haenge: dunkle Walderde / Lehm / Humus (mehrskalig ausgefranst)
	if (earth_mask > 0.01) {
		col = mix(col, earth_col, earth_mask * 0.90);
		norm_mix = mix(norm_mix, earth_n, earth_mask * 0.90);
	}

	// Flache Oberflaechen: satter Moos-/Waldboden mit Laub-/Erd-Durchbruechen
	if (grass_mask > 0.01) {
		col = mix(col, grass_col, grass_mask);
		norm_mix = mix(norm_mix, grass_n, grass_mask);
	}

	// Sand & Kiesel weich am Ufer & in flachen Senken (heller VIP-Quarzsand im Kristallstrand!)
	if (pebble_eff > 0.01) {
		vec3 pebble_col = mix(earth_col, rock_col * 0.92, smoothstep(0.32, 0.72, n_fine));
		col = mix(col, pebble_col, pebble_eff);
		norm_mix = mix(norm_mix, mix(earth_n, rock_n, 0.45), pebble_eff);
	}
	if (sand_mask > 0.01) {
		vec3 crystal_sand = mix(sand_col, vec3(0.96, 0.95, 0.90), 0.76);
		vec3 eff_sand = mix(sand_col * mix(0.88, 1.08, n_micro), crystal_sand, w_crystal);
		col = mix(col, eff_sand, sand_mask);
		norm_mix = mix(norm_mix, sand_n, sand_mask);
	}

	// Schnee auf hohen Gipfeln & Gigant-Berg
	if (snow_mask > 0.01) {
		col = mix(col, snow_col * 0.92, snow_mask);
		norm_mix = mix(norm_mix, snow_n, snow_mask);
	}

	// Exklusive Biom-Bodenfarben & subtile Leucht-Akzente
	vec3 emissive_out = vec3(0.0);

	// Glimmer-Hain: leuchtend blau-tuerkises Schiefermoos + magischer Cyan-/Violett-Schimmer
	if (w_glimmer > 0.01) {
		vec3 g_col = mix(vec3(0.18, 0.34, 0.42), vec3(0.28, 0.50, 0.58), n_macro);
		col = mix(col, g_col, w_glimmer * 0.80);
		float glow_p = smoothstep(0.56, 0.86, vnoise2(wp.xz * 0.22 + vec2(3.1, -4.7)));
		emissive_out += mix(vec3(0.10, 0.62, 0.78), vec3(0.46, 0.24, 0.72), n_patch) * glow_p * w_glimmer * 0.42;
	}
	// Futuro-Sektor: dunkler Graphit-Schiefer + organisches Voronoi-Netz NUR auf flachem Boden
	if (w_futuro > 0.01) {
		vec3 f_col = mix(vec3(0.14, 0.17, 0.22), vec3(0.24, 0.29, 0.35), n_patch);
		vec2 warp = vec2(vnoise2(wp.xz * 0.14), vnoise2(wp.xz * 0.14 + vec2(9.2, -5.7))) - 0.5;
		vec2 net = voronoi_web(wp.xz * 0.19 + warp * 0.68);
		float web_line = 1.0 - smoothstep(0.022, 0.088, net.x);
		float node_glow = (1.0 - smoothstep(0.03, 0.13, net.y)) * 0.35;
		float weather_m = smoothstep(0.26, 0.72, n_macro);
		float ground_only = smoothstep(0.74, 0.92, slope) * (1.0 - cave_mask);
		float net_m = clamp(web_line * 0.85 + node_glow, 0.0, 1.0) * weather_m * ground_only;
		col = mix(col, f_col, w_futuro * 0.78);
		col = mix(col, vec3(0.10, 0.21, 0.27), net_m * w_futuro * 0.34);
		emissive_out += vec3(0.10, 0.72, 0.90) * net_m * w_futuro * 0.28;
	}
	// Kristallstrand: feines Quarz-Glitzern im hellen VIP-Sand
	if (w_crystal > 0.01) {
		float spark = smoothstep(0.84, 0.98, vnoise2(wp.xz * 2.4 + wp.y));
		emissive_out += vec3(0.65, 0.94, 0.92) * spark * w_crystal * sand_mask * 0.32;
	}
	// Ascheforst: verbrannte dunkle Erde + graue Asche + warme Glutrisse
	if (w_ash > 0.01) {
		vec3 burned = mix(vec3(0.11, 0.10, 0.11), vec3(0.36, 0.35, 0.34), smoothstep(0.32, 0.72, n_patch));
		col = mix(col, burned, w_ash * 0.92);
		float ember_crack = smoothstep(0.76, 0.92, vnoise2(wp.xz * 0.42)) * smoothstep(0.55, 0.82, slope);
		emissive_out += vec3(0.95, 0.28, 0.06) * ember_crack * w_ash * 0.42;
	}
	// Sandgebirge: windgerippte gold-ocker Duenen, Verwehungen an Kanten & geschichteter Sandstein
	if (w_sand_m > 0.01) {
		float ripple = sin(wp.x * 1.45 + wp.z * 0.72 + n_patch * 3.8) * 0.5 + 0.5;
		float drift = smoothstep(0.42, 0.78, slope) * smoothstep(0.35, 0.85, n_macro);
		vec3 dune_gold = mix(vec3(0.76, 0.58, 0.34), vec3(0.88, 0.72, 0.46), ripple * 0.65 + n_macro * 0.35);
		dune_gold = mix(dune_gold, vec3(0.93, 0.80, 0.56), drift * 0.32);
		vec3 cliff_ochre = mix(vec3(0.62, 0.38, 0.22), vec3(0.76, 0.52, 0.30), strata);
		vec3 sm_col = mix(cliff_ochre, dune_gold, smoothstep(0.45, 0.78, slope));
		col = mix(col, sm_col, w_sand_m * 0.90);
		if (!skip_normals) {
			norm_mix = mix(norm_mix, mix(rock_n, sand_n, smoothstep(0.45, 0.78, slope)), w_sand_m * 0.85);
		}
	}
	// Zwergenwald: tiefer, feuchter Moos- und Humusboden
	if (w_dwarf > 0.01) {
		vec3 d_moss = mix(vec3(0.14, 0.24, 0.12), vec3(0.24, 0.34, 0.17), n_patch);
		vec3 d_loam = vec3(0.22, 0.18, 0.13);
		vec3 df_col = mix(d_loam, d_moss, smoothstep(0.48, 0.78, slope));
		col = mix(col, df_col, w_dwarf * 0.82);
	}

	// 6-Ebenen-Untergrund (v0.43.0): Erdschicht -> Fels -> Tiefenfels -> Kristalltiefe -> Hollow
	float layer_t = clamp(v_vcol.g, 0.0, 1.0);
	float w_l_earth = 1.0 - smoothstep(0.11, 0.19, layer_t);
	float w_l_fels = smoothstep(0.11, 0.19, layer_t) * (1.0 - smoothstep(0.36, 0.45, layer_t));
	float w_l_tiefen = smoothstep(0.36, 0.45, layer_t) * (1.0 - smoothstep(0.62, 0.70, layer_t));
	float w_l_kristall = smoothstep(0.62, 0.70, layer_t) * (1.0 - smoothstep(0.82, 0.89, layer_t));
	float w_l_hollow = smoothstep(0.82, 0.89, layer_t);

	vec3 earth_ug = earth_col * vec3(0.66, 0.56, 0.46);
	vec3 fels_ug = rock_col * mix(vec3(0.68, 0.71, 0.76), vec3(0.86, 0.88, 0.90), strata * 0.55);
	float fine_crack = smoothstep(0.58, 0.82, vnoise2(wp.xz * 0.55 + wp.y * 0.45));
	vec3 tiefen_ug = rock_col * mix(vec3(0.42, 0.46, 0.52), vec3(0.24, 0.27, 0.32), fine_crack * 0.65);
	vec3 kristall_ug = mix(rock_col * vec3(0.22, 0.38, 0.54), vec3(0.32, 0.58, 0.74), smoothstep(0.55, 0.92, slope) * 0.45);
	vec3 hollow_floor_ash = mix(vec3(0.24, 0.23, 0.23), vec3(0.42, 0.40, 0.39), n_patch);
	vec3 hollow_wall_basalt = rock_col * vec3(0.28, 0.22, 0.21);
	vec3 hollow_ug = mix(hollow_wall_basalt, hollow_floor_ash, smoothstep(0.58, 0.84, slope));

	vec3 ug_rock = (
		earth_ug * w_l_earth +
		fels_ug * w_l_fels +
		tiefen_ug * w_l_tiefen +
		kristall_ug * w_l_kristall +
		hollow_ug * w_l_hollow
	);
	col = mix(col, ug_rock, cave_mask * 0.92);
	col = mix(col, mix(earth_col, clay_tint, 0.45), carved_mask * 0.68);

	// Kristalltiefe: leuchtende Cyan-/Violett-Adern und Frostschimmer
	if (w_l_kristall * cave_mask > 0.01) {
		float km = w_l_kristall * cave_mask;
		vec2 kw = vec2(vnoise2(wp.xz * 0.20 + wp.y * 0.14), vnoise2(wp.zx * 0.22 - wp.y * 0.16)) - 0.5;
		vec2 k_net = voronoi_web(wp.xz * 0.26 + wp.xy * 0.12 + kw * 0.8);
		float c_vein = (1.0 - smoothstep(0.016, 0.082, k_net.x)) * smoothstep(0.30, 0.75, n_patch);
		vec3 c_glow_col = mix(vec3(0.16, 0.80, 1.0), vec3(0.64, 0.34, 1.0), smoothstep(0.30, 0.70, n_macro));
		emissive_out += c_glow_col * c_vein * km * 0.78;
	}

	// Hollow: Glutrisse im Basalt & Lavaboden in Vulkan-Kammern
	if (w_l_hollow * cave_mask > 0.01) {
		float hm = w_l_hollow * cave_mask;
		vec2 mw = vec2(vnoise2(wp.xz * 0.16 + wp.y * 0.13), vnoise2(wp.zx * 0.16 - wp.y * 0.13 + vec2(4.2, -3.1))) - 0.5;
		vec2 m_net = voronoi_web(wp.xz * 0.22 + wp.xy * 0.11 + mw * 0.95);
		float vein_raw = 1.0 - smoothstep(0.012, 0.072, m_net.x);
		float vein_break = smoothstep(0.28, 0.68, vnoise2(wp.xz * 0.25 + wp.y * 0.20));
		float magma_vein = vein_raw * vein_break * (0.68 + 0.32 * sin(TIME * 1.4 + wp.x * 0.3 + wp.z * 0.25));
		vec3 vein_col = mix(vec3(0.76, 0.14, 0.02), vec3(0.95, 0.42, 0.06), smoothstep(0.35, 0.90, magma_vein));
		emissive_out += vein_col * magma_vein * hm * 0.72;
		float lava_floor = (1.0 - smoothstep(11.1, 12.6, wp.y)) * step(0.0, wp.y) * smoothstep(0.55, 0.86, slope) * hm;
		if (lava_floor > 0.01) {
			vec2 lw = vec2(vnoise2(wp.xz * 0.26 + vec2(TIME * 0.03, -TIME * 0.02)), vnoise2(wp.zx * 0.28 + vec2(-TIME * 0.02, TIME * 0.03))) - 0.5;
			float crust = smoothstep(0.28, 0.66, vnoise2(wp.xz * 0.34 + lw * 1.35 + vec2(TIME * 0.025, -TIME * 0.02)));
			float pulse = 0.82 + 0.18 * sin(TIME * 1.6 + wp.x * 0.45 + wp.z * 0.35);
			vec3 lava_col = mix(vec3(0.74, 0.14, 0.015), vec3(0.96, 0.46, 0.07), (1.0 - crust) * pulse);
			col = mix(col, vec3(0.11, 0.08, 0.08), lava_floor * crust);
			emissive_out = mix(emissive_out, lava_col * 0.86, lava_floor * (1.0 - crust * 0.82));
		}
	}

	// Dynamischer nasser Uferstreifen NUR an der Oberflaeche (nie in trockenen Hoehlen!)
	float surf_wet_gate = 1.0 - smoothstep(0.20, 0.65, cave_mask);
	float shore_dark = (1.0 - smoothstep(u_water_level - 0.25, u_water_level + 1.55, wp.y)) * surf_wet_gate;
	float submerged = (1.0 - smoothstep(u_water_level - 0.45, u_water_level + 0.05, wp.y)) * surf_wet_gate;
	float shore_gloss = shore_dark * (1.0 - submerged);
	float dark_wet = clamp(max(shore_dark, u_rain_wetness * 0.72 * surf_wet_gate * smoothstep(0.35, 0.9, slope)), 0.0, 1.0);
	float gloss_wet = clamp(max(shore_gloss, u_rain_wetness * 0.72 * surf_wet_gate * smoothstep(0.35, 0.9, slope) * (1.0 - submerged)), 0.0, 1.0);
	col *= mix(1.0, 0.56, dark_wet);

	NORMAL_MAP = normalize(norm_mix);
	NORMAL_MAP_DEPTH = mix(0.95, 0.45, snow_mask * 0.7 + sand_mask * 0.3);

	float rough = mix(0.92, 0.30, gloss_wet);
	rough = mix(rough, 0.80, snow_mask * (1.0 - u_rain_wetness * 0.35));
	rough = mix(rough, 0.62, w_crystal * sand_mask);
	rough = mix(rough, 0.55, w_futuro * 0.5);
	rough = mix(rough, 0.54, w_l_kristall * cave_mask);

	ALBEDO = col;
	EMISSION = emissive_out;
	ROUGHNESS = rough;
	METALLIC = w_futuro * 0.18;
	SPECULAR = mix(0.16, 0.58, max(gloss_wet, max(w_crystal * sand_mask * 0.6, w_l_kristall * cave_mask * 0.45)));
}
