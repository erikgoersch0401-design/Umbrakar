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

varying vec3 v_world_pos;
varying vec3 v_world_norm;
varying vec3 v_vcol;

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

vec3 sample_triplanar(sampler2D tex, vec3 wp, vec3 w_blend, float scale) {
	vec3 cx = texture(tex, wp.zy * scale).rgb;
	vec3 cy = texture(tex, wp.xz * scale).rgb;
	vec3 cz = texture(tex, wp.xy * scale).rgb;
	return cx * w_blend.x + cy * w_blend.y + cz * w_blend.z;
}

vec3 sample_triplanar_dual(sampler2D tex, vec3 wp, vec3 w_blend, float scale_near, float scale_macro, float macro_mix) {
	vec3 near_s = sample_triplanar(tex, wp, w_blend, scale_near);
	vec3 far_s = sample_triplanar(tex, wp, w_blend, scale_macro);
	return mix(near_s, far_s, macro_mix);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_norm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_vcol = COLOR.rgb;
}

void fragment() {
	vec3 wp = v_world_pos;
	vec3 wn = normalize(v_world_norm);
	float slope = clamp(wn.y, -1.0, 1.0);

	// Scharfe, weiche Triplanar-Gewichte -> kein UV-Strecken an steilen Klippen
	vec3 blend = pow(abs(wn), vec3(4.5));
	blend /= max(blend.x + blend.y + blend.z, 0.0001);

	float n_macro = vnoise2(wp.xz * 0.028) * 0.65 + vnoise2(wp.xz * 0.088) * 0.35;
	float n_patch = vnoise2(wp.xz * 0.13 + vec2(17.3, -9.1));
	float strata = sin(wp.y * 0.85 + n_macro * 4.2) * 0.5 + 0.5;
	float macro_mix = smoothstep(0.28, 0.78, n_macro) * 0.38;

	// Echte 1K CC0-PBR Fotogrammetrie-Texturen (Dual-Scale gegen Kacheln)
	vec3 grass_col = sample_triplanar_dual(tex_grass, wp, blend, u_triplanar_scale * 1.15, u_triplanar_scale * 0.28, macro_mix);
	vec3 earth_col = sample_triplanar_dual(tex_earth, wp, blend, u_triplanar_scale * 1.10, u_triplanar_scale * 0.30, macro_mix);
	vec3 sand_col = sample_triplanar_dual(tex_sand, wp, blend, u_triplanar_scale * 1.35, u_triplanar_scale * 0.34, macro_mix);
	vec3 rock_col = sample_triplanar_dual(tex_rock, wp, blend, u_triplanar_scale * 0.72, u_triplanar_scale * 0.20, macro_mix);
	vec3 snow_col = sample_triplanar_dual(tex_snow, wp, blend, u_triplanar_scale * 0.90, u_triplanar_scale * 0.24, macro_mix);

	vec3 grass_n = sample_triplanar(tex_grass_nor, wp, blend, u_triplanar_scale * 1.15);
	vec3 earth_n = sample_triplanar(tex_earth_nor, wp, blend, u_triplanar_scale * 1.10);
	vec3 sand_n = sample_triplanar(tex_sand_nor, wp, blend, u_triplanar_scale * 1.35);
	vec3 rock_n = sample_triplanar(tex_rock_nor, wp, blend, u_triplanar_scale * 0.72);
	vec3 snow_n = sample_triplanar(tex_snow_nor, wp, blend, u_triplanar_scale * 0.90);

	// Nordische Farb-Balance fuer stimmigen Look (Forest/Valheim-Richtung)
	grass_col *= mix(vec3(0.76, 0.88, 0.66), vec3(0.96, 1.06, 0.82), n_macro);
	rock_col *= mix(0.72, 1.08, strata * 0.55 + n_patch * 0.45);
	vec3 clay_tint = vec3(0.42, 0.32, 0.22);
	earth_col = mix(earth_col, clay_tint, smoothstep(0.35, 0.85, strata) * 0.28);

	float cave_mask = clamp(v_vcol.r, 0.0, 1.0);
	float carved_mask = clamp(v_vcol.b, 0.0, 1.0);

	// Basis: echter zerkluefteter Fels
	vec3 col = rock_col;
	vec3 norm_mix = rock_n;

	// Mittelsteile Haenge: dunkle Walderde / Lehm
	float earth_mask = smoothstep(0.44, 0.70, slope) * (1.0 - smoothstep(u_snow_line - 12.0, u_snow_line + 12.0, wp.y));
	earth_mask *= (1.0 - cave_mask * 0.92);
	col = mix(col, earth_col, earth_mask * 0.92);
	norm_mix = mix(norm_mix, earth_n, earth_mask * 0.92);

	// Flache Oberflaechen: echter Moos-/Waldboden
	float grass_mask = smoothstep(0.64, 0.82, slope) * smoothstep(u_water_level + 1.6, u_water_level + 4.2, wp.y + n_patch * 1.8);
	grass_mask *= (1.0 - smoothstep(u_snow_line - 16.0, u_snow_line + 4.0, wp.y + n_macro * 10.0));
	grass_mask *= (1.0 - cave_mask * 0.95);
	col = mix(col, grass_col, grass_mask);
	norm_mix = mix(norm_mix, grass_n, grass_mask);

	// Sand strikt am Ufer & in flachen Senken
	float sand_height = 1.0 - smoothstep(u_water_level + 0.7, u_water_level + 2.5, wp.y + (n_macro - 0.5) * 1.6);
	float sand_slope = smoothstep(0.48, 0.80, slope);
	float sand_mask = sand_height * sand_slope * (1.0 - cave_mask * 0.9);
	float dirt_rim = smoothstep(u_water_level + 1.5, u_water_level + 2.7, wp.y) * (1.0 - smoothstep(u_water_level + 2.7, u_water_level + 4.3, wp.y)) * sand_slope;
	col = mix(col, earth_col, dirt_rim * 0.55 * (1.0 - cave_mask));
	norm_mix = mix(norm_mix, earth_n, dirt_rim * 0.55 * (1.0 - cave_mask));
	col = mix(col, sand_col, sand_mask);
	norm_mix = mix(norm_mix, sand_n, sand_mask);

	// Schnee auf hohen Gipfeln & Gigant-Berg
	float snow_mask = smoothstep(u_snow_line - 10.0, u_snow_line + 14.0, wp.y + (n_macro - 0.4) * 18.0);
	snow_mask *= smoothstep(0.40, 0.72, slope);
	snow_mask *= (1.0 - cave_mask);
	col = mix(col, snow_col * 0.92, snow_mask);
	norm_mix = mix(norm_mix, snow_n, snow_mask);

	// Hollow-Hoehlenfels & frisch ausgegrabene Erdschichten
	vec3 hollow_rock = rock_col * vec3(0.44, 0.52, 0.64);
	col = mix(col, hollow_rock, cave_mask * 0.88);
	col = mix(col, mix(earth_col, clay_tint, 0.45), carved_mask * 0.68);

	// Dynamischer nasser Uferstreifen (folgt Flut & Ebbe) + Regen-Naesse
	// Wichtig: Unterwasser-Seeboden bleibt dunkel, aber MATT (keine direkte Sonnen-Spiegelung unter Wasser!)
	float shore_dark = 1.0 - smoothstep(u_water_level - 0.25, u_water_level + 1.55, wp.y);
	float submerged = 1.0 - smoothstep(u_water_level - 0.45, u_water_level + 0.05, wp.y);
	float shore_gloss = shore_dark * (1.0 - submerged);
	float dark_wet = clamp(max(shore_dark * (1.0 - cave_mask * 0.4), u_rain_wetness * 0.72 * smoothstep(0.35, 0.9, slope)), 0.0, 1.0);
	float gloss_wet = clamp(max(shore_gloss * (1.0 - cave_mask * 0.4), u_rain_wetness * 0.72 * smoothstep(0.35, 0.9, slope) * (1.0 - submerged)), 0.0, 1.0);
	col *= mix(1.0, 0.56, dark_wet);

	NORMAL_MAP = normalize(norm_mix);
	NORMAL_MAP_DEPTH = mix(0.95, 0.45, snow_mask * 0.7 + sand_mask * 0.3);

	float rough = mix(0.92, 0.30, gloss_wet);
	rough = mix(rough, 0.80, snow_mask * (1.0 - u_rain_wetness * 0.35));

	ALBEDO = col;
	ROUGHNESS = rough;
	METALLIC = 0.0;
	SPECULAR = mix(0.16, 0.58, gloss_wet);
}
