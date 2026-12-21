shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D tex_grass : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_earth : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_sand : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_rock : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_snow : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_rock_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

uniform float u_water_level = 64.0;
uniform float u_snow_line = 108.0;
uniform float u_rain_wetness = 0.0;
uniform float u_triplanar_scale = 0.14;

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

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_norm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_vcol = COLOR.rgb;
}

void fragment() {
	vec3 wp = v_world_pos;
	vec3 wn = normalize(v_world_norm);
	float slope = clamp(wn.y, -1.0, 1.0);

	// Scharfe, aber weiche Triplanar-Gewichte -> kein Textur-Strecken an steilen Haengen
	vec3 blend = pow(abs(wn), vec3(4.0));
	blend /= max(blend.x + blend.y + blend.z, 0.0001);

	float n_macro = vnoise2(wp.xz * 0.032) * 0.65 + vnoise2(wp.xz * 0.095) * 0.35;
	float n_patch = vnoise2(wp.xz * 0.14 + vec2(17.3, -9.1));
	float strata = sin(wp.y * 0.95 + n_macro * 3.8) * 0.5 + 0.5;

	vec3 grass_col = sample_triplanar(tex_grass, wp, blend, u_triplanar_scale * 1.15);
	vec3 earth_col = sample_triplanar(tex_earth, wp, blend, u_triplanar_scale * 1.20);
	vec3 sand_col = sample_triplanar(tex_sand, wp, blend, u_triplanar_scale * 1.35);
	vec3 rock_col = sample_triplanar(tex_rock, wp, blend, u_triplanar_scale * 0.85);
	vec3 snow_col = sample_triplanar(tex_snow, wp, blend, u_triplanar_scale * 1.0);
	vec3 rock_n = sample_triplanar(tex_rock_normal, wp, blend, u_triplanar_scale * 0.9);

	// Natuerliche Variation, damit keine Flaeche eintönig wirkt
	grass_col *= mix(0.84, 1.14, n_macro);
	rock_col *= mix(0.76, 1.12, strata * 0.6 + n_patch * 0.4);
	// Lehm-Schichten an aufgeschnittenen Haengen
	vec3 clay_tint = vec3(0.46, 0.34, 0.22);
	earth_col = mix(earth_col, clay_tint, smoothstep(0.35, 0.85, strata) * 0.42);

	float cave_mask = clamp(v_vcol.r, 0.0, 1.0);
	float carved_mask = clamp(v_vcol.b, 0.0, 1.0);

	// Basis: Fels (steile Waende & Bergruecken)
	vec3 col = rock_col;

	// Mittelsteile Haenge & Unterboden: dunkle Erde / Lehm
	float earth_mask = smoothstep(0.46, 0.72, slope) * (1.0 - smoothstep(u_snow_line - 12.0, u_snow_line + 12.0, wp.y));
	earth_mask *= (1.0 - cave_mask * 0.9);
	col = mix(col, earth_col, earth_mask * 0.92);

	// Flache Oberflaechen: sattes, aber natuerliches nordisches Gras/Moos
	float grass_mask = smoothstep(0.66, 0.84, slope) * smoothstep(u_water_level + 1.8, u_water_level + 4.4, wp.y + n_patch * 1.8);
	grass_mask *= (1.0 - smoothstep(u_snow_line - 16.0, u_snow_line + 4.0, wp.y + n_macro * 10.0));
	grass_mask *= (1.0 - cave_mask * 0.95);
	col = mix(col, grass_col, grass_mask);

	// Sand STRICTLY nur am Ufer & in flachen Senken (KEINE Sand-Decke ueber Landschaften!)
	float sand_height = 1.0 - smoothstep(u_water_level + 0.8, u_water_level + 2.6, wp.y + (n_macro - 0.5) * 1.6);
	float sand_slope = smoothstep(0.50, 0.82, slope);
	float sand_mask = sand_height * sand_slope * (1.0 - cave_mask * 0.9);
	// Weicher Uebergang Sand -> Erde -> Gras
	float dirt_rim = smoothstep(u_water_level + 1.6, u_water_level + 2.8, wp.y) * (1.0 - smoothstep(u_water_level + 2.8, u_water_level + 4.5, wp.y)) * sand_slope;
	col = mix(col, earth_col, dirt_rim * 0.55 * (1.0 - cave_mask));
	col = mix(col, sand_col, sand_mask);

	// Schnee auf hohen Gipfeln & Gigant-Berg mit unscharfer Schneegrenze
	float snow_mask = smoothstep(u_snow_line - 10.0, u_snow_line + 14.0, wp.y + (n_macro - 0.4) * 18.0);
	snow_mask *= smoothstep(0.38, 0.72, slope);
	snow_mask *= (1.0 - cave_mask);
	col = mix(col, snow_col, snow_mask);

	// Hollow-Hoehlenfels & frisch ausgegrabene Erdschichten
	vec3 hollow_rock = rock_col * vec3(0.46, 0.54, 0.66);
	col = mix(col, hollow_rock, cave_mask * 0.86);
	col = mix(col, mix(earth_col, clay_tint, 0.5), carved_mask * 0.72);

	// Dynamischer nasser Uferstreifen (folgt Flut & Ebbe!) + Regen-Naesse
	float shore_wet = 1.0 - smoothstep(u_water_level - 0.25, u_water_level + 1.45, wp.y);
	float wetness = clamp(max(shore_wet * (1.0 - cave_mask * 0.4), u_rain_wetness * 0.75 * smoothstep(0.35, 0.9, slope)), 0.0, 1.0);
	col *= mix(1.0, 0.58, wetness);

	// Triplanare Normal-Detail-Wirkung vor allem auf Fels & Erde
	float normal_strength = mix(0.28, 0.75, 1.0 - grass_mask * 0.7 - snow_mask * 0.8);
	NORMAL_MAP = rock_n;
	NORMAL_MAP_DEPTH = normal_strength;

	float rough = mix(0.88, 0.24, wetness);
	rough = mix(rough, 0.78, snow_mask * (1.0 - u_rain_wetness * 0.4));

	ALBEDO = col;
	ROUGHNESS = rough;
	METALLIC = 0.02 + wetness * 0.05;
	SPECULAR = mix(0.32, 0.68, wetness);
}
