shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

// Ultra-leichter Horizon-Shader fuer Fernring B (880..2380 m):
// Kein discard (volles Early-Z), kein Triplanar, keine Normalmaps -> nur 2 Texture-Fetches/Fragment!
// Stimmige alpine Farbwelt & Luftperspektive nach Grafik-Referenz Bild 01 & Bild 12.
uniform sampler2DArray tex_biome_diff : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D u_biome_map : filter_nearest, repeat_disable;

uniform vec2 u_biome_origin = vec2(-2560.0, -2560.0);
uniform float u_biome_cell_m = 80.0;
uniform float u_biome_map_size = 64.0;
uniform float u_water_level = 64.0;
uniform float u_snow_line = 108.0;
uniform float u_rain_wetness = 0.0;
uniform vec3 u_sky_horizon : source_color = vec3(0.68, 0.80, 0.92);
uniform vec3 u_aerial_color : source_color = vec3(0.44, 0.60, 0.77);
uniform float u_dusk_factor = 0.0;
uniform vec3 u_sun_dir = vec3(0.3, 0.6, -0.7);
uniform float u_anim_time = 0.0;

const float BIOME_SCALES[17] = {
	0.06, 0.07, 0.07, 0.08, 0.06,
	0.06, 0.05, 0.05, 0.07, 0.06,
	0.06, 0.07, 0.06, 0.06, 0.06,
	0.06, 0.07
};

varying vec3 v_world_pos;
varying vec3 v_world_norm;
varying float v_canopy;
varying float v_relief;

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

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_norm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_relief = clamp(COLOR.g, 0.0, 1.0);
	v_canopy = clamp(COLOR.b, 0.0, 1.0);
}

void fragment() {
	vec3 wp = v_world_pos;
	vec3 wn = normalize(v_world_norm);
	float slope = clamp(wn.y, -1.0, 1.0);
	float cam_dist = length(wp - CAMERA_POSITION_WORLD);

	float n_macro = vnoise2(wp.xz * 0.014) * 0.65 + vnoise2(wp.xz * 0.042) * 0.35;
	float strata = sin(wp.y * 0.48 + n_macro * 4.2) * 0.5 + 0.5;
	float strata_ledge = smoothstep(0.58, 0.86, sin(wp.y * 0.28 + n_macro * 2.5) * 0.5 + 0.5);
	float gully_m = smoothstep(0.52, 0.16, v_relief);
	float ridge_m = smoothstep(0.56, 0.88, v_relief);

	float map_span = max(1.0, u_biome_cell_m * u_biome_map_size);
	vec2 b_uv = clamp((wp.xz - u_biome_origin) / map_span, vec2(0.0), vec2(1.0));
	vec4 bm = texture(u_biome_map, b_uv);
	int b_l1 = clamp(int(floor(bm.r * 255.0 + 0.5)), 0, 16);
	float is_alpine = bm.a;

	float sc = BIOME_SCALES[b_l1];
	vec3 col = texture(tex_biome_diff, vec3(wp.xz * sc, float(b_l1))).rgb;

	// Identische Farbabstimmung wie hollow_terrain.gdshader (nahtloser Uebergang Ring A -> Ring B!)
	if (b_l1 == 10) {
		col *= vec3(0.80, 0.70, 0.54);
	} else if (b_l1 == 0 || b_l1 == 2 || b_l1 == 4) {
		col *= vec3(0.54, 0.68, 0.40);
	} else if (b_l1 == 1) {
		col *= vec3(0.68, 0.74, 0.54);
	} else if (b_l1 == 6) {
		col = min(col, vec3(0.76, 0.80, 0.84));
	} else if (b_l1 == 15) {
		col = mix(col, vec3(0.11, 0.10, 0.095) * mix(0.75, 1.25, n_macro), 0.80);
	}

	// Waldkronen-Daempfung auf fernen Waldhaengen (verhindert kahle gruene Huegel!)
	if (v_canopy > 0.01) {
		vec3 canopy_col = (b_l1 == 2)
			? vec3(0.16, 0.28, 0.12)
			: ((b_l1 == 15) ? vec3(0.10, 0.09, 0.09) : vec3(0.09, 0.20, 0.12));
		canopy_col *= mix(0.80, 1.18, n_macro);
		col = mix(col, canopy_col, v_canopy * 0.76);
	}

	// Schutthalden- & Moos-Uebergang unterhalb der alpinen Schneegrenze (Ziel 01, 12)
	float eff_snow_line = mix(u_snow_line, 96.0, is_alpine);
	if (b_l1 == 1 || b_l1 == 4 || b_l1 == 7 || b_l1 == 6) {
		float scree_band = smoothstep(eff_snow_line - 30.0, eff_snow_line - 8.0, wp.y + (n_macro - 0.5) * 14.0)
			* (1.0 - smoothstep(eff_snow_line + 4.0, eff_snow_line + 20.0, wp.y));
		vec3 scree_col = mix(vec3(0.24, 0.30, 0.18), vec3(0.32, 0.34, 0.37), smoothstep(0.42, 0.74, n_macro + (1.0 - slope) * 0.4));
		col = mix(col, scree_col, scree_band * 0.55);
	}

	// Alpine Felswaende & waagerechte Schichtstufen (auch bei Alpinschnee b_l1 == 6 -> markanter dunkler Alpenfels!)
	float alpine_steep = smoothstep(u_water_level + 22.0, u_water_level + 58.0, wp.y);
	float cliff_hi = mix(0.74, 0.91, alpine_steep);
	float cliff_lo = mix(0.44, 0.68, alpine_steep);
	float cliff_mask = 1.0 - smoothstep(cliff_lo, cliff_hi, slope + (n_macro - 0.5) * 0.10);
	vec3 alpine_rock = vec3(0.24, 0.27, 0.32)
		* mix(0.70, 1.18, strata * 0.50 + strata_ledge * 0.28 + ridge_m * 0.22)
		* mix(1.0, 0.74, gully_m * 0.68);
	vec3 rock_col = (b_l1 == 10)
		? vec3(0.52, 0.36, 0.22) * mix(0.82, 1.12, strata)
		: alpine_rock;
	col = mix(col, rock_col, cliff_mask * 0.95);

	// Unscharfe alpine Schneegrenze mit Firn-Zungen in Erosionsrinnen & auf Felsbaendern (Ziel 01, 12, Ziel_Berg)
	bool biome_allows_snow = (b_l1 == 1 || b_l1 == 4 || b_l1 == 5 || b_l1 == 7 || b_l1 == 6);
	float snow_mask = 0.0;
	if (biome_allows_snow) {
		float snow_alt = smoothstep(eff_snow_line - 10.0, eff_snow_line + 16.0, wp.y + (n_macro - 0.44) * 20.0 + gully_m * 14.0);
		float snow_slope = smoothstep(0.76, 0.93, slope + gully_m * 0.15 + strata_ledge * 0.06) * (1.0 - cliff_mask * 0.76);
		snow_mask = snow_alt * snow_slope;
		vec3 snow_col = mix(vec3(0.78, 0.82, 0.87), vec3(0.92, 0.72, 0.62), u_dusk_factor * 0.52);
		col = mix(col, snow_col, snow_mask * 0.95);
	}

	// Relief-Modulation (Grate hell, Erosionsrinnen dunkel)
	col *= mix(0.84, 1.10, strata * 0.45 + n_macro * 0.30 + v_relief * 0.25) * mix(0.78, 1.05, smoothstep(0.32, 0.85, slope));
	col *= mix(1.0, 0.82, clamp(u_rain_wetness, 0.0, 1.0));

	// Gerichtetes rosa-goldenes Alpengluehen am Abend & tiefe blaue Talschatten (Ziel 13)
	vec3 alpen_emis = vec3(0.0);
	if (u_dusk_factor > 0.02) {
		float sun_facing = smoothstep(0.05, 0.68, dot(wn, normalize(u_sun_dir)));
		float alpen_elev = smoothstep(eff_snow_line - 16.0, eff_snow_line + 28.0, wp.y);
		float alpen_w = sun_facing * alpen_elev * u_dusk_factor;
		col = mix(col, col * vec3(1.22, 0.82, 0.68) + vec3(0.18, 0.07, 0.04), alpen_w * 0.65);
		alpen_emis = vec3(0.24, 0.09, 0.05) * alpen_w * mix(0.45, 1.0, snow_mask);
		float valley_shade = (1.0 - sun_facing) * (1.0 - alpen_elev) * u_dusk_factor;
		col = mix(col, col * vec3(0.68, 0.78, 1.06), valley_shade * 0.55);
	}

	// Nahtlose blaue Luftperspektive (Bild 01, 12, 13)
	float haze_t = smoothstep(420.0, 2280.0, cam_dist);
	float elev_clear = 1.0 - smoothstep(u_water_level + 10.0, u_water_level + 125.0, wp.y) * 0.34;
	vec3 haze_col = mix(u_aerial_color, u_sky_horizon, smoothstep(950.0, 2320.0, cam_dist) * 0.65);
	col = mix(col, haze_col, clamp(haze_t * elev_clear * 0.66, 0.0, 0.74));

	ALBEDO = col;
	EMISSION = alpen_emis;
	ROUGHNESS = 0.94;
	METALLIC = 0.0;
	SPECULAR = 0.12;
}
