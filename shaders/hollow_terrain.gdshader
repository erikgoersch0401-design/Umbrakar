shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform float u_water_level = 64.0;
uniform float u_snow_line = 112.0;

varying vec3 v_world_pos;
varying vec3 v_world_norm;
varying vec3 v_vcol;

float hash31(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float noise3(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);

	float n000 = hash31(i + vec3(0.0, 0.0, 0.0));
	float n100 = hash31(i + vec3(1.0, 0.0, 0.0));
	float n010 = hash31(i + vec3(0.0, 1.0, 0.0));
	float n110 = hash31(i + vec3(1.0, 1.0, 0.0));
	float n001 = hash31(i + vec3(0.0, 0.0, 1.0));
	float n101 = hash31(i + vec3(1.0, 0.0, 1.0));
	float n011 = hash31(i + vec3(0.0, 1.0, 1.0));
	float n111 = hash31(i + vec3(1.0, 1.0, 1.0));

	float nx00 = mix(n000, n100, f.x);
	float nx10 = mix(n010, n110, f.x);
	float nx01 = mix(n001, n101, f.x);
	float nx11 = mix(n011, n111, f.x);
	float nxy0 = mix(nx00, nx10, f.y);
	float nxy1 = mix(nx01, nx11, f.y);
	return mix(nxy0, nxy1, f.z);
}

float fbm3(vec3 p) {
	float v = 0.0;
	float a = 0.5;
	v += noise3(p) * a; p *= 2.07; a *= 0.5;
	v += noise3(p) * a; p *= 2.11; a *= 0.5;
	v += noise3(p) * a;
	return v;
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
	float n_macro = fbm3(wp * 0.075);
	float n_detail = fbm3(wp * 0.42);
	float strata = sin(wp.y * 1.45 + n_macro * 3.5) * 0.5 + 0.5;

	// Basis: dunkler nordischer Schiefer & Basalt (kein Minecraft-Grau!)
	vec3 slate_dark = vec3(0.13, 0.16, 0.20);
	vec3 slate_mid = vec3(0.24, 0.29, 0.34);
	vec3 rock_col = mix(slate_dark, slate_mid, clamp(strata * 0.65 + n_detail * 0.45, 0.0, 1.0));

	// Moos & Waldboden (flache Stellen ueber Wasser — gedämpftes Nordisch-Oliv/Blaugrün)
	vec3 moss_dark = vec3(0.14, 0.21, 0.16);
	vec3 moss_mid = vec3(0.22, 0.31, 0.22);
	vec3 moss_col = mix(moss_dark, moss_mid, clamp(n_macro * 0.7 + n_detail * 0.4, 0.0, 1.0));

	// Ufer-Kies & Sand
	vec3 shore_dry = vec3(0.39, 0.38, 0.34);
	vec3 shore_wet = vec3(0.14, 0.16, 0.18);
	vec3 gravel_col = mix(shore_dry * 0.85, shore_dry * 1.08, n_detail);

	// Schnee auf hohen Gipfeln & Gigant-Berg
	vec3 snow_col = mix(vec3(0.76, 0.82, 0.88), vec3(0.90, 0.94, 0.98), n_detail);

	// Hoehlen-Gestein (tiefere Hollow-Schichten mit kaltem Blau-Stich)
	vec3 hollow_rock = mix(vec3(0.08, 0.11, 0.16), vec3(0.17, 0.22, 0.28), strata * 0.6 + n_detail * 0.4);
	vec3 carved_strata = mix(vec3(0.28, 0.23, 0.18), vec3(0.42, 0.36, 0.29), strata);

	// Blenden nach Steilheit, Hoehe, Hoehlenmaske & Tidenstand
	float cave_mask = clamp(v_vcol.r, 0.0, 1.0);
	float carved_mask = clamp(v_vcol.b, 0.0, 1.0);

	float moss_mask = smoothstep(0.56, 0.80, slope) * smoothstep(u_water_level + 1.1, u_water_level + 3.4, wp.y);
	moss_mask *= (1.0 - smoothstep(u_snow_line - 14.0, u_snow_line + 8.0, wp.y));
	moss_mask *= (1.0 - cave_mask * 0.92);

	vec3 col = mix(rock_col, moss_col, moss_mask);

	// Kueste / Kies-Strand (inkl. dynamischem nassem Flut-Band!)
	float shore_band = 1.0 - smoothstep(u_water_level + 1.2, u_water_level + 4.0, wp.y);
	shore_band *= (1.0 - cave_mask * 0.85);
	float wetness = 1.0 - smoothstep(u_water_level - 0.1, u_water_level + 1.65, wp.y);
	vec3 final_shore = mix(gravel_col, shore_wet, wetness * 0.85);
	col = mix(col, final_shore, shore_band * 0.88);

	// Schnee auf den Gipfeln
	float snow_mask = smoothstep(u_snow_line - 8.0, u_snow_line + 14.0, wp.y + n_macro * 14.0);
	snow_mask *= smoothstep(0.42, 0.78, slope);
	snow_mask *= (1.0 - cave_mask);
	col = mix(col, snow_col, snow_mask);

	// Tiefe Hollow-Bereiche + frisch gegrabener Fels
	col = mix(col, hollow_rock, cave_mask * 0.88);
	col = mix(col, carved_strata, carved_mask * 0.55);

	// Feine dunkle Kluft-Struktur in den Ritzen (bricht grosse Flaechen auf)
	float crevice = smoothstep(0.28, 0.72, n_detail);
	col *= mix(0.84, 1.08, crevice);

	// Nasses Material glaenzt dezent bei Flut
	float rough = mix(0.90, 0.30, wetness * (1.0 - cave_mask * 0.4));
	rough = mix(rough, 0.62, cave_mask * 0.45);
	rough = mix(rough, 0.82, snow_mask);

	ALBEDO = col;
	ROUGHNESS = rough;
	METALLIC = 0.04 + cave_mask * 0.06;
	SPECULAR = mix(0.28, 0.58, wetness);
}
