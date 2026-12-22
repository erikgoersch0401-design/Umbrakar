shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

// Dehnbare 3-Schichten-Terrain-Shader (Felsen unten, Erde darueber, Wiese oben)
// COLOR.rgb = normalisierte Schicht-Gewichte (R=Felsen, G=Wiese, B=Erde), Summe = 1.0
// COLOR.a   = Hohlraum-/Stapelfehler-Markierung (1.0 = Fehler)
// UV        = Welt-XZ in Metern
// UV2       = (Kollisions-Abweichung in m, Hangneigung in Grad)

uniform sampler2D tex_grass : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_grass_nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_earth : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_earth_nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_rock : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_rock_nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

uniform vec4 u_meadow_color_deep : source_color = vec4(0.306, 0.431, 0.184, 1.0);
uniform vec4 u_meadow_color_sun  : source_color = vec4(0.482, 0.561, 0.271, 1.0);
uniform vec4 u_earth_color       : source_color = vec4(0.357, 0.278, 0.196, 1.0);
uniform vec4 u_rock_color        : source_color = vec4(0.486, 0.502, 0.494, 1.0);

uniform float u_water_level = 64.0;
uniform float u_rain_wetness = 0.0;
uniform float u_world_scale = 0.18;
uniform float u_macro_scale = 0.041;
uniform int u_debug_mode = 0;

varying vec3 v_world_pos;
varying vec3 v_world_norm;
varying vec4 v_weights;
varying vec2 v_meta;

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

vec3 triplanar_sample(sampler2D tex, vec3 wp, vec3 wb, float s) {
	vec3 cx = texture(tex, wp.zy * s).rgb;
	vec3 cy = texture(tex, wp.xz * s).rgb;
	vec3 cz = texture(tex, wp.xy * s).rgb;
	return cx * wb.x + cy * wb.y + cz * wb.z;
}

vec3 triplanar_dual(sampler2D tex, vec3 wp, vec3 wb, float s_near, float s_macro, float m) {
	vec3 a = triplanar_sample(tex, wp, wb, s_near);
	vec3 b = triplanar_sample(tex, wp, wb, s_macro);
	return mix(a, b, m);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_norm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_weights = COLOR;
	v_meta = UV2;
}

void fragment() {
	vec3 wp = v_world_pos;
	vec3 wn = normalize(v_world_norm);
	vec3 wb = pow(abs(wn), vec3(4.0));
	wb /= max(wb.x + wb.y + wb.z, 0.0001);

	float w_r = max(0.0, v_weights.r);
	float w_m = max(0.0, v_weights.g);
	float w_e = max(0.0, v_weights.b);
	float w_sum = max(0.0001, w_r + w_m + w_e);
	w_r /= w_sum;
	w_m /= w_sum;
	w_e /= w_sum;

	// Pruef-Ansichten fuer das Biom-Labor (unshaded via EMISSION fuer klare Lesbarkeit)
	if (u_debug_mode == 1) {
		ALBEDO = vec3(0.0);
		EMISSION = vec3(w_r, w_m, w_e) * 0.92;
		ROUGHNESS = 1.0;
	} else if (u_debug_mode == 2) {
		ALBEDO = vec3(0.0);
		EMISSION = (v_weights.a > 0.5 ? vec3(0.95, 0.12, 0.12) : vec3(0.14, 0.62, 0.34)) * 0.90;
		ROUGHNESS = 1.0;
	} else if (u_debug_mode == 3) {
		float s_deg = v_meta.y;
		vec3 sc = vec3(0.16, 0.68, 0.30);
		if (s_deg > 46.0) {
			sc = vec3(0.88, 0.16, 0.16);
		} else if (s_deg > 30.0) {
			sc = vec3(0.95, 0.72, 0.12);
		}
		ALBEDO = vec3(0.0);
		EMISSION = sc * 0.90;
		ROUGHNESS = 1.0;
	} else if (u_debug_mode == 4) {
		float err = clamp(v_meta.x * 2.5, 0.0, 1.0);
		ALBEDO = vec3(0.0);
		EMISSION = mix(vec3(0.10, 0.42, 0.92), vec3(0.98, 0.18, 0.12), err) * 0.90;
		ROUGHNESS = 1.0;
	} else if (u_debug_mode == 5) {
		vec2 cell = abs(fract(wp.xz / 16.0 + 0.5) - 0.5) * 16.0;
		float edge = smoothstep(0.24, 0.04, min(cell.x, cell.y));
		ALBEDO = vec3(0.0);
		EMISSION = mix(vec3(0.18, 0.22, 0.28), vec3(0.22, 0.78, 1.0), edge) * 0.95;
		ROUGHNESS = 1.0;
	} else {
		// Normale PBR-Schichten im Weltmassstab (dehnbar ohne sichtbare Kachelung)
		float macro_n = vnoise2(wp.xz * 0.055);
		float detail_n = vnoise2(wp.xz * 0.37);
		float cam_dist = length(CAMERA_POSITION_WORLD - wp);
		float macro_mix = clamp(0.26 + smoothstep(18.0, 95.0, cam_dist) * 0.44, 0.0, 0.75);

		// Wiese (Weltmassstab, Farbvariation nach Makro-Noise)
		vec3 g_tex = mix(
			texture(tex_grass, wp.xz * u_world_scale).rgb,
			texture(tex_grass, wp.xz * u_macro_scale + vec2(0.31, 0.17)).rgb,
			macro_mix
		);
		vec3 g_tint = mix(u_meadow_color_deep.rgb, u_meadow_color_sun.rgb, macro_n * 0.7 + detail_n * 0.3);
		vec3 c_meadow = mix(g_tex * vec3(0.88, 1.02, 0.80), g_tint * (0.75 + g_tex.g * 0.55), 0.48);

		// Erde (dunkler an Ufern, heller an trockenen Boeschungen)
		vec3 e_tex = mix(
			texture(tex_earth, wp.xz * (u_world_scale * 1.15)).rgb,
			texture(tex_earth, wp.xz * (u_macro_scale * 1.35) + vec2(0.13, 0.47)).rgb,
			macro_mix
		);
		float shore_wet = clamp(1.0 - (wp.y - u_water_level) / 1.8, 0.0, 1.0);
		vec3 c_earth = e_tex * (u_earth_color.rgb * 1.75);
		c_earth *= mix(1.05, 0.56, shore_wet);

		// Felsen (triplanar gegen Verschmieren an Steilwaenden + Schichtung)
		vec3 r_tex = triplanar_dual(tex_rock, wp, wb, u_world_scale * 0.85, u_macro_scale * 1.1, macro_mix);
		float strata = 0.86 + 0.22 * vnoise2(vec2(wp.y * 0.75, wp.x * 0.08 + wp.z * 0.08));
		float high_light = clamp((wp.y - 72.0) / 38.0, 0.0, 0.22);
		vec3 c_rock = r_tex * (u_rock_color.rgb * 1.55) * strata + vec3(high_light * 0.35);

		// Hoehenbasiertes PBR-Blending (2018-Stil: Gras/Erde/Fels brechen in Ritzen scharf statt teigig zu verschwimmen)
		float h_m = dot(g_tex, vec3(0.299, 0.587, 0.114)) + detail_n * 0.18;
		float h_e = dot(e_tex, vec3(0.299, 0.587, 0.114)) + (detail_n - 0.5) * 0.14;
		float h_r = dot(r_tex, vec3(0.299, 0.587, 0.114)) + strata * 0.12 - 0.08;
		float blend_depth = 0.22;
		float ma = max(max(w_m + h_m * 0.42, w_e + h_e * 0.42), w_r + h_r * 0.42) - blend_depth;
		float wm_b = max(0.0, (w_m + h_m * 0.42) - ma);
		float we_b = max(0.0, (w_e + h_e * 0.42) - ma);
		float wr_b = max(0.0, (w_r + h_r * 0.42) - ma);
		float bs = max(0.0001, wr_b + we_b + wm_b);
		wr_b /= bs; we_b /= bs; wm_b /= bs;

		vec3 col = c_rock * wr_b + c_earth * we_b + c_meadow * wm_b;
		// Subtile Mikro-AO in Vertiefungen fuer realistische Tiefe
		float h_mix = h_m * wm_b + h_e * we_b + h_r * wr_b;
		float micro_ao = mix(0.84, 1.04, clamp(h_mix, 0.0, 1.0));
		col *= micro_ao;

		// Regen & Naesse (dunkler + Pfuetzen nur auf Erde/Wiese, Ablauf auf Felsen)
		float wet = clamp(u_rain_wetness + shore_wet * 0.65, 0.0, 1.0);
		float darken = mix(1.0, mix(0.68, 0.76, wm_b), wet);
		col *= darken;
		float puddle_mask = smoothstep(0.68, 0.86, vnoise2(wp.xz * 0.24)) * u_rain_wetness * (wm_b + we_b) * smoothstep(0.88, 0.98, wn.y);
		float rough = wr_b * 0.80 + we_b * 0.88 + wm_b * 0.90;
		rough = mix(rough, 0.14, puddle_mask);
		rough = mix(rough, rough * 0.56, wet * (0.4 + 0.6 * wr_b));

		// Normalmaps kombiniert mit knackigerer Tiefenwirkung
		vec3 n_m = texture(tex_grass_nor, wp.xz * u_world_scale).rgb;
		vec3 n_e = texture(tex_earth_nor, wp.xz * (u_world_scale * 1.15)).rgb;
		vec3 n_r = triplanar_sample(tex_rock_nor, wp, wb, u_world_scale * 0.85);
		vec3 n_mix = normalize(n_m * wm_b + n_e * we_b + n_r * wr_b);

		ALBEDO = clamp(col, vec3(0.0), vec3(1.0));
		ROUGHNESS = clamp(rough, 0.12, 0.98);
		SPECULAR = mix(0.34, 0.66, puddle_mask + wet * 0.25);
		NORMAL_MAP = n_mix;
		NORMAL_MAP_DEPTH = 0.85 + wr_b * 0.45;
		AO = clamp(micro_ao, 0.78, 1.0);
	}
}
