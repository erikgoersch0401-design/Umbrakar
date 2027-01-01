shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// 17-Schichten 1K-PBR-Biom-Boden-Arrays (v0.44.0):
// 0=Wiesen&Hochland(grass), 1=Fichtenwald, 2=Buchenwald, 3=Zwergenwald, 4=Bergwiese,
// 5=Frosttundra, 6=Alpinschnee(sauber), 7=Gebirge&Gigant-Fels, 8=Naturstrand(Kiesel),
// 9=Steppe&Savanne, 10=Sandgebirge, 11=Glimmerstrand, 12=Glimmer-Hain, 13=Futuro-Sektor,
// 14=Aschensaum, 15=Ascheforst, 16=Feuerhoehle-Basalt
// Emissive-Array (0..3): 0=Glimmer-Hain(12), 1=Futuro-Sektor(13), 2=Ascheforst(15), 3=Feuerhoehle(16)
// Gesamt: exakt 10 Sampler (weniger als bisherige 11 -> sicher unter OpenGL-Limit).
uniform sampler2DArray tex_biome_diff : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray tex_biome_nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray tex_biome_rough : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray tex_biome_emis : source_color, filter_linear_mipmap_anisotropic, repeat_enable;

uniform sampler2D tex_earth : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_earth_nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_rock : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_rock_nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

uniform sampler2D u_loaded_chunk_mask : filter_nearest, repeat_disable;
uniform sampler2D u_biome_map : filter_nearest, repeat_disable;

uniform vec2 u_biome_origin = vec2(-320.0, -320.0);
uniform float u_biome_cell_m = 10.0;
uniform float u_biome_map_size = 64.0;

uniform float u_water_level = 64.0;
uniform float u_snow_line = 108.0;
uniform float u_rain_wetness = 0.0;
uniform float u_triplanar_scale = 0.16;
uniform float u_is_distant_terrain = 0.0;
uniform vec2 u_mask_origin_chunk = vec2(0.0, 0.0);
uniform float u_mask_size = 128.0;
uniform vec2 u_distant_center = vec2(0.0, 0.0);
uniform float u_distant_max_radius = 1140.0;
uniform float u_anim_time = 0.0;
uniform vec3 u_sky_horizon : source_color = vec3(0.68, 0.80, 0.92);
uniform vec3 u_aerial_color : source_color = vec3(0.44, 0.60, 0.77);
uniform float u_dusk_factor = 0.0;
uniform vec3 u_sun_dir = vec3(0.3, 0.6, -0.7);

// Exakte empfohlene Triplanar-Skalen aus BIOME_GROUNDS_MAPPING.json (Layer 0..16)
const float BIOME_SCALES[17] = {
	0.20, 0.24, 0.24, 0.26, 0.22,
	0.20, 0.18, 0.18, 0.25, 0.22,
	0.20, 0.24, 0.22, 0.22, 0.22,
	0.22, 0.24
};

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

// Organisches Voronoi-Netz fuer Kristalltiefe/Hollow-Adern (behaelt v0.9-Kompatibilitaet)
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
	if (w_blend.y > 0.72) {
		return texture(tex, wp.xz * scale).rgb;
	}
	vec3 acc = vec3(0.0);
	float w_sum = 0.0;
	if (w_blend.x > 0.08) {
		acc += texture(tex, wp.zy * scale).rgb * w_blend.x;
		w_sum += w_blend.x;
	}
	if (w_blend.y > 0.08) {
		acc += texture(tex, wp.xz * scale).rgb * w_blend.y;
		w_sum += w_blend.y;
	}
	if (w_blend.z > 0.08) {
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

vec3 sample_arr_triplanar(sampler2DArray arr, int layer, vec3 wp, vec3 w_blend, float scale) {
	float fl = float(layer);
	if (w_blend.y > 0.72) {
		return texture(arr, vec3(wp.xz * scale, fl)).rgb;
	}
	vec3 acc = vec3(0.0);
	float w_sum = 0.0;
	if (w_blend.x > 0.08) {
		acc += texture(arr, vec3(wp.zy * scale, fl)).rgb * w_blend.x;
		w_sum += w_blend.x;
	}
	if (w_blend.y > 0.08) {
		acc += texture(arr, vec3(wp.xz * scale, fl)).rgb * w_blend.y;
		w_sum += w_blend.y;
	}
	if (w_blend.z > 0.08) {
		acc += texture(arr, vec3(wp.xy * scale, fl)).rgb * w_blend.z;
		w_sum += w_blend.z;
	}
	return acc / max(w_sum, 0.0001);
}

int emis_layer_for_ground(int ground_layer) {
	if (ground_layer == 12) return 0; // glimmer_hain
	if (ground_layer == 13) return 1; // futuro_sektor
	if (ground_layer == 15) return 2; // ascheforst
	if (ground_layer == 16) return 3; // feuerhoehle_basalt
	return -1;
}

float emis_gain_for_ground(int ground_layer, float slope, float cave_mask) {
	if (ground_layer == 12) return 0.72;
	if (ground_layer == 13) return 0.78 * smoothstep(0.55, 0.82, slope) * (1.0 - cave_mask);
	if (ground_layer == 15) return 0.26;
	if (ground_layer == 16) return 0.92;
	return 0.0;
}

void sample_biome_layer(int layer, vec3 wp, vec3 blend, float macro_mix, bool far_tex, bool skip_normals, bool skip_rough, float slope, float cave_mask, out vec3 out_col, out vec3 out_nor, out float out_rough, out vec3 out_emis) {
	float sc = BIOME_SCALES[layer];
	vec3 flat_n = vec3(0.5, 0.5, 1.0);
	out_col = sample_arr_triplanar(tex_biome_diff, layer, wp, blend, sc);
	if (!far_tex) {
		// Sanfte Makro-Variation verhindert sichtbare Kachelmuster auf grossen Ebenen
		vec3 far_c = sample_arr_triplanar(tex_biome_diff, layer, wp, blend, sc * 0.28);
		out_col = mix(out_col, far_c, macro_mix * 0.26);
	}
	out_nor = skip_normals ? flat_n : sample_arr_triplanar(tex_biome_nor, layer, wp, blend, sc);
	out_rough = skip_rough ? 0.90 : clamp(sample_arr_triplanar(tex_biome_rough, layer, wp, blend, sc).r, 0.15, 0.99);
	out_emis = vec3(0.0);
	int el = emis_layer_for_ground(layer);
	if (el >= 0) {
		float gain = emis_gain_for_ground(layer, slope, cave_mask);
		if (gain > 0.001) {
			vec3 e_raw = sample_arr_triplanar(tex_biome_emis, el, wp, blend, sc);
			out_emis = e_raw * gain;
		}
	}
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
		float l0 = _chunk_loaded_at(wp.xz + vec2(-6.0, -6.0));
		float l1 = _chunk_loaded_at(wp.xz + vec2(6.0, -6.0));
		float l2 = _chunk_loaded_at(wp.xz + vec2(-6.0, 6.0));
		float l3 = _chunk_loaded_at(wp.xz + vec2(6.0, 6.0));
		if (min(min(l0, l1), min(l2, l3)) > 0.5) {
			discard;
		}
	}

	vec3 wn = normalize(v_world_norm);
	float slope = clamp(wn.y, -1.0, 1.0);
	float cam_dist = length(wp - CAMERA_POSITION_WORLD);
	bool is_dist = (u_is_distant_terrain > 0.5);
	bool far_tex = is_dist || (cam_dist > 55.0);
	bool skip_normals = is_dist || (cam_dist > 70.0);
	bool skip_rough = is_dist || (cam_dist > 50.0);

	// Scharfe, weiche Triplanar-Gewichte -> kein UV-Strecken an steilen Klippen
	vec3 blend = pow(abs(wn), vec3(4.5));
	blend /= max(blend.x + blend.y + blend.z, 0.0001);

	float n_macro = vnoise2(wp.xz * 0.028) * 0.65 + vnoise2(wp.xz * 0.088) * 0.35;
	float n_patch = vnoise2(wp.xz * 0.13 + vec2(17.3, -9.1));
	float n_fine = far_tex ? 0.5 : vnoise2(wp.xz * 0.38 + vec2(-11.4, 23.7));
	float n_micro = far_tex ? 0.5 : vnoise2(wp.xz * 1.15 + wp.y * 0.45);
	float strata = sin(wp.y * 0.92 + n_macro * 4.6 + n_fine * 1.4) * 0.5 + 0.5;
	float macro_mix = smoothstep(0.24, 0.80, n_macro);
	float high_cliff_m = smoothstep(u_water_level + 18.0, u_water_level + 36.0, wp.y) * (1.0 - smoothstep(0.46, 0.72, slope));

	float cave_mask = clamp(v_vcol.r, 0.0, 1.0);
	float layer_t = clamp(v_vcol.g, 0.0, 1.0);
	float carved_mask = is_dist ? 0.0 : clamp(v_vcol.b, 0.0, 1.0);
	float canopy_cov = is_dist ? clamp(v_vcol.b, 0.0, 1.0) : 0.0;
	float w_crystal_v = clamp(v_bio2.x, 0.0, 1.0) * (1.0 - cave_mask);

	// Organisch gewarpter 64x64 Biom-Map-Lookup (weiche kurvige Grenzen statt Pixel-Treppen)
	vec2 b_warp = (is_dist || cam_dist > 140.0)
		? vec2(0.0)
		: ((vec2(vnoise2(wp.xz * 0.032), vnoise2(wp.xz * 0.032 + vec2(13.7, -7.3))) - 0.5) * (u_biome_cell_m * 1.34));
	float map_span = max(1.0, u_biome_cell_m * u_biome_map_size);
	vec2 b_uv = clamp((wp.xz + b_warp - u_biome_origin) / map_span, vec2(0.0), vec2(1.0));
	vec4 bm = texture(u_biome_map, b_uv);
	int b_l1 = clamp(int(floor(bm.r * 255.0 + 0.5)), 0, 16);
	int b_l2 = clamp(int(floor(bm.g * 255.0 + 0.5)), 0, 16);
	float b_w2 = clamp(bm.b, 0.0, 0.5);
	float is_alpine = bm.a;

	// 1) Primaeren 1K-PBR-Biom-Boden direkt mit voller Treue abtasten (Fast-Path: 1 Schicht!)
	vec3 flat_n = vec3(0.5, 0.5, 1.0);
	vec3 col = vec3(0.35);
	vec3 norm_mix = flat_n;
	float base_rough = 0.88;
	vec3 emissive_out = vec3(0.0);

	sample_biome_layer(b_l1, wp, blend, macro_mix, far_tex, skip_normals, skip_rough, slope, cave_mask, col, norm_mix, base_rough, emissive_out);

	if (b_l2 != b_l1 && b_w2 >= 0.01) {
		vec3 col2; vec3 nor2; float rough2; vec3 emis2;
		sample_biome_layer(b_l2, wp, blend, macro_mix, far_tex, skip_normals, skip_rough, slope, cave_mask, col2, nor2, rough2, emis2);
		float h1_proxy = dot(col, vec3(0.299, 0.587, 0.114)) + (1.0 - base_rough) * 0.25;
		float h2_proxy = dot(col2, vec3(0.299, 0.587, 0.114)) + (1.0 - rough2) * 0.25;
		float raw_f = clamp(b_w2 + (n_patch - 0.5) * 0.14 + (n_fine - 0.5) * 0.06, 0.0, 1.0);
		float feather = clamp((raw_f + (h2_proxy - h1_proxy) * 0.38 - 0.5) * 2.4 + 0.5, 0.0, 1.0);
		col = mix(col, col2, feather);
		norm_mix = mix(norm_mix, nor2, feather);
		base_rough = mix(base_rough, rough2, feather);
		emissive_out = mix(emissive_out, emis2, feather);
	}

	// Leichte Mikro-Tiefe & sanfte Spalten-AO ohne die originalen 1K-PBR-Farben zu vermatschen
	col *= mix(0.90, 1.06, n_micro);
	float luma_ao = dot(col, vec3(0.30, 0.59, 0.11));
	col *= mix(0.84, 1.04, clamp(luma_ao * 1.15 + 0.15, 0.0, 1.0));
	// Sandgebirge (10): warmes Gold-Ocker gegen ueberbelichteten weissen Sand
	if (b_l1 == 10 && cave_mask < 0.2) {
		col *= vec3(0.80, 0.70, 0.54);
	} else if ((b_l1 == 0 || b_l1 == 2 || b_l1 == 4) && cave_mask < 0.2) {
		// Sattes natuerliches Wiesen-/Almgruen statt grellem Pastell-Weissgruen
		col *= vec3(0.54, 0.68, 0.40);
	} else if (b_l1 == 1 && cave_mask < 0.2) {
		// Fichtenwald: erdig-moosiger Nadelboden statt blassem Graubeige
		col *= vec3(0.68, 0.74, 0.54);
	} else if (b_l1 == 6 && cave_mask < 0.2) {
		col = min(col, vec3(0.76, 0.80, 0.84));
	} else if (b_l1 == 7 && cave_mask < 0.2) {
		// Untere Berg-Auslaeufer (<96m): sattes Alpenmoos/-gras auf flachen Terrassen statt blankem weissem Stein (Ziel 01, 08)
		float foothill_turf = (1.0 - smoothstep(86.0, 102.0, wp.y + (n_macro - 0.5) * 10.0)) * smoothstep(0.68, 0.86, slope + (n_patch - 0.5) * 0.08);
		vec3 alpine_turf = vec3(0.22, 0.31, 0.14) * mix(0.84, 1.14, n_patch * 0.55 + n_micro * 0.45);
		col = mix(col * vec3(0.72, 0.74, 0.78), alpine_turf, foothill_turf * 0.90);
	} else if (b_l1 == 15 && cave_mask < 0.2) {
		// Ascheforst: Kachel-Linien (Farbe + Normal-Map-Rand) eliminieren, matte Vulkanasche-Erde & fleckweise Glut
		vec3 ash_dark = vec3(0.11, 0.10, 0.095) * mix(0.62, 1.32, n_macro * 0.55 + n_patch * 0.45) * mix(0.86, 1.14, n_micro);
		col = mix(col, ash_dark, 0.80);
		norm_mix = mix(norm_mix, vec3(0.5, 0.5, 1.0), 0.82);
		base_rough = max(base_rough, 0.96);
		emissive_out *= smoothstep(0.58, 0.90, n_patch) * 0.52;
	}

	// Fern-Relief-Modulation (inkl. Konkavitaet aus COLOR.g) & Waldkronen-Teppich im DistantTerrain (Ring A)
	float gully_hold = is_dist ? smoothstep(0.52, 0.16, layer_t) : 0.0;
	float ridge_crest = is_dist ? smoothstep(0.56, 0.88, layer_t) : 0.0;
	if (is_dist && cave_mask < 0.2) {
		if (canopy_cov > 0.01) {
			vec3 canopy_col = (b_l1 == 2)
				? vec3(0.16, 0.28, 0.12)
				: ((b_l1 == 15) ? vec3(0.10, 0.09, 0.09) : vec3(0.09, 0.20, 0.12));
			canopy_col *= mix(0.82, 1.16, n_macro * 0.65 + n_patch * 0.35);
			col = mix(col, canopy_col, canopy_cov * 0.75);
		}
		float dist_strata = mix(0.84, 1.10, strata * 0.45 + n_macro * 0.30 + layer_t * 0.25);
		float dist_slope_shade = mix(0.78, 1.05, smoothstep(0.32, 0.85, slope));
		col *= dist_strata * dist_slope_shade;
	}

	// 2) Fels, Hang-Schichtung, Strand-Uebergang & alpine Schneegrenze
	bool is_clean_ground = (b_l1 == 6 || b_l1 == 7 || b_l1 == 8 || b_l1 == 10 || b_l1 == 11 || b_l1 == 13 || b_l1 == 5);
	float alpine_steep = smoothstep(u_water_level + 22.0, u_water_level + 58.0, wp.y);
	float cliff_hi = mix(0.74, 0.91, alpine_steep);
	float cliff_lo = mix(0.42, 0.68, alpine_steep);
	float cliff_mask = (1.0 - smoothstep(cliff_lo, cliff_hi, slope + (n_patch - 0.5) * 0.10)) * (1.0 - cave_mask);
	float foothill_earth_allow = (b_l1 == 7) ? (1.0 - smoothstep(86.0, 102.0, wp.y + (n_macro - 0.5) * 10.0)) : 0.0;
	float earth_allow = is_clean_ground ? mix(0.16, 0.88, foothill_earth_allow) : 0.90;
	float earth_slope_mask = smoothstep(0.30, 0.54, slope) * (1.0 - smoothstep(0.70, 0.87, slope)) * (1.0 - cave_mask) * earth_allow;
	bool biome_allows_snow = (b_l1 == 1 || b_l1 == 4 || b_l1 == 5 || b_l1 == 7 || b_l1 == 6);
	float eff_snow_line = mix(u_snow_line, 96.0, is_alpine);
	float snow_alt_m = smoothstep(eff_snow_line - 10.0, eff_snow_line + 16.0, wp.y + (n_macro - 0.44) * 20.0 + (n_patch - 0.5) * 9.0 + gully_hold * 14.0);
	float snow_ledge = smoothstep(0.64, 0.88, sin(wp.y * 0.46 + n_macro * 2.8) * 0.5 + 0.5);
	float snow_slope_m = smoothstep(0.76, 0.93, slope + gully_hold * 0.15 + snow_ledge * 0.06) * (1.0 - cliff_mask * 0.76);
	float snow_mask = biome_allows_snow ? (snow_alt_m * snow_slope_m * (1.0 - cave_mask)) : 0.0;

	// 3-Zonen-Strandverlauf (Ziel 07): glänzend-nasser Spuelsaum -> trockener Sand -> erdiger Saum -> Gras
	float shore_warp = (n_macro - 0.5) * 1.45 + (n_patch - 0.5) * 0.65;
	float shore_y = wp.y + shore_warp;
	float shore_slope_ok = smoothstep(0.42, 0.82, slope) * (1.0 - cave_mask);
	float shore_sand_zone = (1.0 - smoothstep(u_water_level + 0.6, u_water_level + 2.85, shore_y)) * shore_slope_ok;
	float shore_earth_belt = smoothstep(u_water_level + 1.55, u_water_level + 2.55, shore_y) * (1.0 - smoothstep(u_water_level + 2.85, u_water_level + 4.35, shore_y)) * shore_slope_ok;
	// Nicht auf Futuro/Frosttundra/Ascheforst durch fremden Strandsand uebermalen
	float shore_allow = (b_l1 == 8 || b_l1 == 11) ? 0.94 : ((b_l1 == 5 || b_l1 == 13 || b_l1 == 15) ? 0.0 : 0.72);
	float shore_blend = shore_sand_zone * shore_allow;
	float shore_earth_w = shore_earth_belt * ((b_l1 == 5 || b_l1 == 13 || b_l1 == 15 || b_l1 == 10) ? 0.0 : 0.56);

	bool need_rock = (cave_mask > 0.01) || (cliff_mask > 0.01);
	bool need_earth = (cave_mask > 0.01) || (earth_slope_mask > 0.01) || (carved_mask > 0.01) || (shore_earth_w > 0.01);

	vec3 rock_col = vec3(0.30, 0.32, 0.36);
	vec3 rock_n = flat_n;
	if (need_rock) {
		rock_col = sample_triplanar_dual_smart(tex_rock, wp, blend, u_triplanar_scale * 0.78, u_triplanar_scale * 0.22, macro_mix * 0.44, far_tex);
		if (!skip_normals) {
			rock_n = sample_triplanar_smart(tex_rock_nor, wp, blend, u_triplanar_scale * 0.78);
		}
		float strata_ledge = smoothstep(0.56, 0.86, sin(wp.y * 0.46 + n_macro * 2.8 + n_fine * 0.9) * 0.5 + 0.5);
		float gully_streak = smoothstep(0.24, 0.78, vnoise2(vec2(wp.x * 0.085 + wp.z * 0.085, wp.y * 0.022)));
		vec3 alpine_slate = vec3(0.24, 0.27, 0.31);
		rock_col = mix(rock_col * mix(0.76, 1.12, n_patch * 0.50 + strata * 0.32 + strata_ledge * 0.18), alpine_slate, 0.34);
		rock_col *= mix(1.0, mix(0.60, 1.16, strata * 0.65 + strata_ledge * 0.35), high_cliff_m * 0.90);
		rock_col *= mix(0.84, 1.06, gully_streak) * mix(1.0, 0.76, gully_hold * 0.65) * mix(1.0, 1.12, ridge_crest * 0.50);
		rock_col *= mix(0.88, 1.08, n_fine * 0.55 + n_micro * 0.45);
	}

	vec3 earth_col = vec3(0.34, 0.24, 0.16);
	vec3 earth_n = flat_n;
	if (need_earth) {
		earth_col = sample_triplanar_dual_smart(tex_earth, wp, blend, u_triplanar_scale * 1.18, u_triplanar_scale * 0.30, macro_mix * 0.44, far_tex);
		if (!skip_normals) {
			earth_n = sample_triplanar_smart(tex_earth_nor, wp, blend, u_triplanar_scale * 1.18);
		}
		earth_col *= mix(0.84, 1.08, n_micro);
	}

	// Schutthalden- & Alpenmoos-Uebergang unterhalb der Schneegrenze (Ziel 01, 12)
	if ((b_l1 == 1 || b_l1 == 4 || b_l1 == 7 || b_l1 == 6) && cave_mask < 0.2) {
		float scree_band = smoothstep(eff_snow_line - 30.0, eff_snow_line - 8.0, wp.y + (n_macro - 0.5) * 14.0)
			* (1.0 - smoothstep(eff_snow_line + 4.0, eff_snow_line + 20.0, wp.y)) * (1.0 - snow_mask);
		if (scree_band > 0.01) {
			vec3 moss_t = vec3(0.22, 0.29, 0.16) * mix(0.85, 1.12, n_patch);
			vec3 scree_t = vec3(0.32, 0.34, 0.37) * mix(0.80, 1.16, n_micro * 0.5 + n_patch * 0.5);
			vec3 trans_col = mix(moss_t, scree_t, smoothstep(0.36, 0.72, (1.0 - slope) * 1.2 + n_macro * 0.45));
			col = mix(col, trans_col, scree_band * 0.62);
			base_rough = mix(base_rough, 0.94, scree_band * 0.55);
		}
	}

	if (cliff_mask > 0.01) {
		// In Fels-/Berg-Biomen zerkluefteten Alpenfels einblenden (b_l1==6 Alpinschnee bleibt an Steilwaenden DUNKEL-FELS!)
		vec3 c_rock_use = rock_col;
		vec3 n_rock_use = rock_n;
		if (b_l1 == 10) {
			vec3 sandstone_strata = vec3(0.56, 0.37, 0.22) * mix(0.75, 1.12, strata) * mix(0.85, 1.08, n_patch);
			c_rock_use = mix(col * vec3(0.88, 0.78, 0.66), sandstone_strata, 0.68);
			n_rock_use = mix(norm_mix, rock_n, 0.55);
		} else if (b_l1 == 7) {
			c_rock_use = mix(col * mix(0.76, 1.10, strata), rock_col, 0.52);
			n_rock_use = mix(norm_mix, rock_n, 0.52);
		} else if (b_l1 == 6) {
			c_rock_use = rock_col * vec3(0.86, 0.90, 0.96);
			n_rock_use = rock_n;
		}
		float h_grass = dot(col, vec3(0.299, 0.587, 0.114));
		float h_rock = dot(c_rock_use, vec3(0.299, 0.587, 0.114)) + 0.14 * strata;
		float cliff_hb = clamp((cliff_mask * 0.94 + (h_rock - h_grass) * 0.28 - 0.5) * 2.3 + 0.5, 0.0, 1.0);
		col = mix(col, c_rock_use, cliff_hb * 0.96);
		norm_mix = mix(norm_mix, n_rock_use, cliff_hb * 0.92);
		base_rough = mix(base_rough, 0.91, cliff_hb * 0.78);
		emissive_out *= (1.0 - cliff_hb * 0.85);
	}

	// Realistische 3-Schicht-Hang-Erde (Ziel 08): dunkler Oberboden + Rasen-Ueberhang -> Ocker-Lehm -> feuchter Fuss
	if (earth_slope_mask > 0.01) {
		float slope_jitter = (n_fine - 0.5) * 0.08 + (n_patch - 0.5) * 0.05;
		float top_humus_m = smoothstep(0.58, 0.75, slope + slope_jitter);
		float overhang_ao = smoothstep(0.66, 0.76, slope + slope_jitter) * (1.0 - smoothstep(0.76, 0.84, slope + slope_jitter));
		float damp_toe_m = (1.0 - smoothstep(0.36, 0.52, slope)) * smoothstep(u_water_level + 16.0, u_water_level + 1.0, wp.y);
		vec3 humus_col = earth_col * vec3(0.46, 0.36, 0.26);
		vec3 clay_ochre = earth_col * vec3(1.16, 0.88, 0.58) * mix(0.84, 1.14, strata * 0.60 + n_micro * 0.40);
		vec3 toe_mud = earth_col * vec3(0.56, 0.46, 0.36);
		vec3 layered_earth = mix(clay_ochre, humus_col, top_humus_m * 0.85);
		layered_earth = mix(layered_earth, toe_mud, damp_toe_m * 0.72);
		layered_earth *= (1.0 - overhang_ao * 0.34);
		float pebble_fleck = smoothstep(0.76, 0.94, n_micro) * (1.0 - top_humus_m);
		layered_earth = mix(layered_earth, vec3(0.46, 0.44, 0.40), pebble_fleck * 0.32);
		col = mix(col, layered_earth, earth_slope_mask * 0.78);
		norm_mix = mix(norm_mix, earth_n, earth_slope_mask * 0.74);
		base_rough = mix(base_rough, mix(0.92, 0.54, damp_toe_m), earth_slope_mask * 0.70);
	}

	// Erdiger Uebergangsguertel zwischen Strand-Sand und Wiese/Wald (Ziel 07)
	if (shore_earth_w > 0.01) {
		float feather_e = shore_earth_w * smoothstep(0.24, 0.76, n_patch * 0.65 + n_fine * 0.35);
		col = mix(col, earth_col * vec3(0.94, 0.84, 0.68), feather_e);
		norm_mix = mix(norm_mix, earth_n, feather_e * 0.65);
		base_rough = mix(base_rough, 0.92, feather_e * 0.60);
	}

	if (shore_blend > 0.01 && b_l1 != 8 && b_l1 != 11) {
		int shore_layer = (w_crystal_v > 0.35 || b_l1 == 12) ? 11 : 8;
		vec3 sh_col; vec3 sh_nor; float sh_rough; vec3 sh_emis;
		sample_biome_layer(shore_layer, wp, blend, macro_mix, far_tex, skip_normals, skip_rough, slope, cave_mask, sh_col, sh_nor, sh_rough, sh_emis);
		// Dezente Windrippel-Struktur im trockenen Strandsand (Ziel 07)
		float dry_zone = smoothstep(u_water_level + 0.75, u_water_level + 1.65, wp.y);
		if (!far_tex && dry_zone > 0.05) {
			float ripple = sin(wp.x * 3.1 + wp.z * 2.3 + n_fine * 2.8) * 0.5 + 0.5;
			sh_col *= mix(1.0, mix(0.94, 1.05, ripple), dry_zone * 0.65);
		}
		float shore_feathered = clamp(shore_blend * (0.78 + 0.34 * n_patch), 0.0, 1.0);
		col = mix(col, sh_col, shore_feathered);
		norm_mix = mix(norm_mix, sh_nor, shore_feathered);
		base_rough = mix(base_rough, sh_rough, shore_feathered);
	}

	if (snow_mask > 0.01 && biome_allows_snow) {
		vec3 sn_col; vec3 sn_nor; float sn_rough; vec3 sn_emis;
		sample_biome_layer(6, wp, blend, macro_mix, far_tex, skip_normals, skip_rough, slope, cave_mask, sn_col, sn_nor, sn_rough, sn_emis);
		sn_col = min(sn_col, vec3(0.78, 0.82, 0.87));
		sn_col = mix(sn_col, vec3(0.92, 0.74, 0.64), u_dusk_factor * 0.42);
		col = mix(col, sn_col, snow_mask * 0.96);
		norm_mix = mix(norm_mix, sn_nor, snow_mask * 0.92);
		base_rough = mix(base_rough, max(sn_rough, 0.76), snow_mask * 0.88);
		emissive_out *= (1.0 - snow_mask);
	}

	// Feines Quarz-Glitzern am Glimmerstrand
	if ((b_l1 == 11 || w_crystal_v > 0.25) && cave_mask < 0.2 && cam_dist < 48.0) {
		float spark = smoothstep(0.84, 0.98, vnoise2(wp.xz * 2.4 + wp.y));
		float cm_w = max(w_crystal_v, b_l1 == 11 ? 1.0 : 0.0) * (1.0 - cave_mask);
		emissive_out += vec3(0.55, 0.92, 0.96) * spark * cm_w * 0.26;
	}

	// 3) 6-Ebenen-Untergrund (v0.43.0 + v0.44.0 echter 1K-Basalt-Glut-Boden fuer Feuerhoehle & Hollow!)
	float w_l_earth = 1.0 - smoothstep(0.11, 0.19, layer_t);
	float w_l_fels = smoothstep(0.11, 0.19, layer_t) * (1.0 - smoothstep(0.36, 0.45, layer_t));
	float w_l_tiefen = smoothstep(0.36, 0.45, layer_t) * (1.0 - smoothstep(0.62, 0.70, layer_t));
	float w_l_kristall = smoothstep(0.62, 0.70, layer_t) * (1.0 - smoothstep(0.82, 0.89, layer_t));
	float w_l_hollow = smoothstep(0.82, 0.89, layer_t);

	if (cave_mask > 0.01) {
		vec3 earth_ug = earth_col * vec3(0.66, 0.56, 0.46);
		vec3 fels_ug = rock_col * mix(vec3(0.68, 0.71, 0.76), vec3(0.86, 0.88, 0.90), strata * 0.55);
		float fine_crack = far_tex ? 0.35 : smoothstep(0.58, 0.82, vnoise2(wp.xz * 0.55 + wp.y * 0.45));
		vec3 tiefen_ug = rock_col * mix(vec3(0.42, 0.46, 0.52), vec3(0.24, 0.27, 0.32), fine_crack * 0.65);
		vec3 kristall_ug = rock_col * mix(vec3(0.56, 0.74, 0.92), vec3(0.78, 0.95, 1.12), smoothstep(0.45, 0.90, slope) * 0.50);
		vec3 hollow_ug = rock_col * vec3(0.28, 0.22, 0.21);
		vec3 hollow_nor = rock_n;
		float hollow_rough = 0.88;
		vec3 hollow_emis = vec3(0.0);

		if (w_l_hollow > 0.01) {
			sample_biome_layer(16, wp, blend, macro_mix, far_tex, skip_normals, skip_rough, slope, cave_mask, hollow_ug, hollow_nor, hollow_rough, hollow_emis);
			float pulse = 0.86 + 0.14 * sin(u_anim_time * 1.45 + wp.x * 0.28 + wp.z * 0.24);
			hollow_emis *= pulse;
			vec3 ash_floor = mix(vec3(0.26, 0.25, 0.25), vec3(0.42, 0.40, 0.39), n_patch);
			if (wp.y < 0.0) {
				hollow_ug = mix(hollow_ug, ash_floor, smoothstep(0.68, 0.90, slope) * 0.45);
			}
		}

		vec3 ug_rock = (
			earth_ug * w_l_earth +
			fels_ug * w_l_fels +
			tiefen_ug * w_l_tiefen +
			kristall_ug * w_l_kristall +
			hollow_ug * w_l_hollow
		);
		col = mix(col, ug_rock, cave_mask * 0.94);
		norm_mix = mix(norm_mix, mix(rock_n, hollow_nor, w_l_hollow), cave_mask * 0.90);
		base_rough = mix(base_rough, mix(0.90, hollow_rough, w_l_hollow), cave_mask * 0.85);
		emissive_out = mix(emissive_out, hollow_emis, w_l_hollow * cave_mask);

		// Kristalltiefe: feine organische Mineral-Adern (Voronoi nur im Nahbereich <= 38 m!)
		if (w_l_kristall > 0.01 && cam_dist < 38.0) {
			float km = w_l_kristall * cave_mask;
			vec2 kw = vec2(vnoise2(wp.xz * 0.20 + wp.y * 0.14), vnoise2(wp.zx * 0.22 - wp.y * 0.16)) - 0.5;
			vec2 k_net = voronoi_web(wp.xz * 0.26 + wp.xy * 0.12 + kw * 0.8);
			float pocket_mask = smoothstep(0.56, 0.86, n_patch) * smoothstep(0.38, 0.82, n_fine);
			float c_vein = (1.0 - smoothstep(0.005, 0.026, k_net.x)) * pocket_mask;
			float glint = smoothstep(0.88, 0.985, n_micro) * smoothstep(0.35, 0.80, n_fine);
			vec3 c_glow_col = mix(vec3(0.18, 0.68, 0.86), vec3(0.46, 0.32, 0.82), smoothstep(0.30, 0.72, n_macro));
			emissive_out += c_glow_col * (c_vein * 0.20 + glint * 0.16) * km;
		}
		// Hohlstein-/Unterwelt-Grenzschicht: gluehende Magma-Adern an der Tiefenbarriere (layer_t ~ 0.75..0.87)
		float hohlstein_band = smoothstep(0.74, 0.79, layer_t) * (1.0 - smoothstep(0.84, 0.89, layer_t));
		if (hohlstein_band > 0.01 && cam_dist < 48.0) {
			float m_crack = smoothstep(0.58, 0.84, vnoise2(wp.xz * 0.34 + vec2(wp.y * 0.28, -wp.y * 0.22)));
			float m_pulse = 0.85 + 0.15 * sin(u_anim_time * 1.8 + wp.x * 0.32 + wp.z * 0.26);
			vec3 magma_glow = vec3(1.0, 0.34, 0.04) * (0.45 + 0.95 * m_crack) * m_pulse;
			col = mix(col, vec3(0.24, 0.11, 0.08), hohlstein_band * cave_mask * 0.55);
			emissive_out += magma_glow * hohlstein_band * cave_mask * 0.85;
		}
	}

	if (carved_mask > 0.01) {
		col = mix(col, earth_col * vec3(0.92, 0.86, 0.80), carved_mask * 0.62);
	}

	// Dynamischer glaenzend-nasser Spuelsaum & Regen-Pfuetzen (Ziel 07, Ziel 11) NUR an der Oberflaeche!
	float surf_wet_gate = 1.0 - smoothstep(0.20, 0.65, cave_mask);
	float swash_jitter = (n_patch - 0.5) * 0.26;
	float shore_dark = (1.0 - smoothstep(u_water_level - 0.25, u_water_level + 1.25 + swash_jitter, wp.y)) * surf_wet_gate;
	float submerged = (1.0 - smoothstep(u_water_level - 0.45, u_water_level + 0.05, wp.y)) * surf_wet_gate;
	float shore_gloss = shore_dark * (1.0 - submerged);
	float rain_puddle = 0.0;
	if (u_rain_wetness > 0.05 && surf_wet_gate > 0.2 && !is_dist && cam_dist < 85.0 && wp.y > u_water_level + 0.45) {
		rain_puddle = smoothstep(0.58, 0.76, n_patch * 0.65 + n_fine * 0.35)
			* smoothstep(0.86, 0.96, slope)
			* clamp(u_rain_wetness, 0.0, 1.0)
			* (1.0 - snow_mask)
			* surf_wet_gate;
	}
	float dark_wet = clamp(max(shore_dark * 0.84, max(u_rain_wetness * 0.66 * surf_wet_gate * smoothstep(0.32, 0.90, slope), rain_puddle * 0.72)), 0.0, 1.0);
	float gloss_wet = clamp(max(shore_gloss * 0.95, u_rain_wetness * 0.72 * surf_wet_gate * smoothstep(0.35, 0.90, slope) * (1.0 - submerged)), 0.0, 1.0);
	col *= mix(1.0, 0.54, dark_wet);

	// Gerichtetes rosa-goldenes Alpengluehen am Gigant-Berg & tiefe blaue Talschatten (Ziel 13)
	if (u_dusk_factor > 0.02 && cave_mask < 0.2) {
		float sun_facing = smoothstep(0.05, 0.68, dot(wn, normalize(u_sun_dir)));
		float alpen_elev = smoothstep(eff_snow_line - 16.0, eff_snow_line + 28.0, wp.y);
		float alpen_w = sun_facing * alpen_elev * u_dusk_factor;
		col = mix(col, col * vec3(1.22, 0.82, 0.68) + vec3(0.18, 0.07, 0.04), alpen_w * 0.64);
		emissive_out += vec3(0.22, 0.085, 0.045) * alpen_w * mix(0.42, 1.0, snow_mask);
		float valley_shade = (1.0 - sun_facing) * (1.0 - alpen_elev) * u_dusk_factor;
		col = mix(col, col * vec3(0.70, 0.80, 1.06), valley_shade * 0.48);
	}

	vec3 final_norm = mix(norm_mix, vec3(0.5, 0.5, 1.0), rain_puddle * 0.85);
	NORMAL_MAP = normalize(final_norm);
	NORMAL_MAP_DEPTH = (b_l1 == 10 && cave_mask < 0.2) ? 1.18 : mix(1.08, 0.52, max(snow_mask * 0.65, rain_puddle * 0.85));

	float rough = mix(base_rough, 0.20, gloss_wet);
	rough = mix(rough, 0.08, rain_puddle);
	rough = mix(rough, 0.38, w_l_kristall * cave_mask);

	// Nahtlose blaue Luftperspektive ab 420 m (identisch zu hollow_horizon.gdshader fuer Ring-A -> Ring-B Uebergang)
	if (cam_dist > 420.0 && cave_mask < 0.2) {
		float haze_t = smoothstep(420.0, 2280.0, cam_dist);
		float elev_clear = 1.0 - smoothstep(u_water_level + 10.0, u_water_level + 125.0, wp.y) * 0.34;
		vec3 haze_col = mix(u_aerial_color, u_sky_horizon, smoothstep(950.0, 2320.0, cam_dist) * 0.65);
		col = mix(col, haze_col, clamp(haze_t * elev_clear * 0.66, 0.0, 0.74));
	}

	ALBEDO = col;
	EMISSION = emissive_out;
	ROUGHNESS = clamp(rough, 0.07, 0.99);
	METALLIC = (b_l1 == 13 ? 0.16 * (1.0 - cave_mask) : 0.0);
	SPECULAR = mix(0.22, 0.68, max(max(gloss_wet, rain_puddle), max(w_crystal_v * 0.55, w_l_kristall * cave_mask * 0.55)));
}
