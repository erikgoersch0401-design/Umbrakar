shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D tex_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_rough : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_moss : source_color, filter_linear_mipmap_anisotropic, repeat_enable;

uniform vec3 u_tint : source_color = vec3(1.0, 1.0, 1.0);
uniform float u_triplanar_scale = 0.42;
uniform float u_moss_amount = 0.48;
uniform float u_rain_wetness = 0.0;
uniform float u_base_roughness = 0.90;
uniform vec3 u_emissive_color : source_color = vec3(0.0, 0.0, 0.0);
uniform float u_emissive_strength = 0.0;

varying vec3 v_world_pos;
varying vec3 v_world_norm;
varying vec4 v_inst_col;
varying vec4 v_inst_custom;
varying float v_local_y;

float _rock_hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

float _rock_vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(_rock_hash21(i), _rock_hash21(i + vec2(1.0, 0.0)), f.x),
		mix(_rock_hash21(i + vec2(0.0, 1.0)), _rock_hash21(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

vec3 sample_triplanar(sampler2D tex, vec3 wp, vec3 w_blend, float scale) {
	vec3 cx = texture(tex, wp.zy * scale).rgb;
	vec3 cy = texture(tex, wp.xz * scale).rgb;
	vec3 cz = texture(tex, wp.xy * scale).rgb;
	return cx * w_blend.x + cy * w_blend.y + cz * w_blend.z;
}

vec3 hue_to_emissive(float h) {
	if (h < 0.14) return vec3(0.14, 0.82, 1.0);   // Kaltes Cyan (Futuro/Glimmer)
	if (h < 0.28) return vec3(0.45, 0.96, 0.90);  // Aquamarin-Quarz (Kristallstrand)
	if (h < 0.60) return vec3(0.68, 0.34, 1.0);   // Violett-Glimmer
	return vec3(1.0, 0.36, 0.08);                 // Warmes Glut-Orange (Ascheforst)
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_norm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_inst_col = COLOR;
	v_inst_custom = INSTANCE_CUSTOM;
	v_local_y = VERTEX.y;
}

void fragment() {
	vec3 wp = v_world_pos;
	vec3 wn = normalize(v_world_norm);
	float cam_dist = length(wp - CAMERA_POSITION_WORLD);
	vec3 blend = pow(abs(wn), vec3(4.5));
	blend /= max(blend.x + blend.y + blend.z, 0.0001);

	bool is_inst = v_inst_custom.x > 0.01;
	float scale = is_inst ? 0.80 : u_triplanar_scale;
	vec3 tint = is_inst ? (v_inst_col.rgb * 1.18) : u_tint;
	float base_rough = is_inst ? v_inst_custom.x : u_base_roughness;
	float coat_amt = is_inst ? v_inst_custom.y : u_moss_amount;
	float coat_type = is_inst ? v_inst_custom.z : 0.0;
	float em_str = is_inst ? (v_inst_col.a * 2.0) : u_emissive_strength;
	vec3 em_col = is_inst ? hue_to_emissive(v_inst_custom.w) : u_emissive_color;

	vec3 alb = sample_triplanar(tex_albedo, wp, blend, scale) * tint;
	vec3 nor = vec3(0.5, 0.5, 1.0);
	float r_tex = base_rough;
	if (cam_dist < 110.0) {
		vec3 nor_macro = sample_triplanar(tex_normal, wp, blend, scale);
		if (cam_dist < 65.0) {
			vec3 nor_micro = sample_triplanar(tex_normal, wp, blend, scale * 2.5);
			nor = normalize(mix(nor_macro, nor_micro, 0.38));
		} else {
			nor = normalize(nor_macro);
		}
		r_tex = sample_triplanar(tex_rough, wp, blend, scale).r;
	}

	// Organische Bruch-Spalten & Kanten-Mikrokontrast fuer kantige Felsen (Ziel 09, 10)
	float n_patch = _rock_vnoise(wp.xz * 0.85 + vec2(wp.y * 0.65, -wp.y * 0.45));
	float n_fine = (cam_dist < 65.0) ? _rock_vnoise(wp.xz * 2.8 + vec2(wp.y * 2.1, wp.x * 1.3)) : 0.5;
	float crevice = smoothstep(0.24, 0.78, nor.r * 0.55 + nor.g * 0.45);
	alb *= mix(0.82, 1.12, crevice * 0.65 + n_patch * 0.35);

	// Wetterseiten-Moos (Nordwest + Oberseite, organisch aufgebrochen) & Biom-Ueberzuege (Ziel 09)
	// 0=Moos, 0.33=Quarz/Salz, 0.66=Asche, 1.0=Futuro-Metall
	vec3 weather_dir = normalize(vec3(-0.38, 0.86, -0.34));
	float dir_align = dot(wn, weather_dir);
	float moss_noise = n_patch * 0.65 + n_fine * 0.35;
	float top_mask = smoothstep(0.36, 0.78, dir_align + (moss_noise - 0.5) * 0.42) * smoothstep(-0.10, 0.35, wn.y) * coat_amt;
	vec3 coat_col = vec3(0.22, 0.33, 0.14);
	float coat_metal = 0.0;
	if (coat_type > 0.85) {
		coat_col = vec3(0.22, 0.28, 0.36);
		coat_metal = 0.52 * top_mask;
	} else if (coat_type > 0.50) {
		coat_col = vec3(0.34, 0.33, 0.32);
	} else if (coat_type > 0.18) {
		coat_col = vec3(0.88, 0.91, 0.93);
	} else if (top_mask > 0.01 && cam_dist < 110.0) {
		vec3 m_tex = sample_triplanar(tex_moss, wp, blend, scale * 1.10);
		coat_col = m_tex * mix(vec3(0.56, 0.76, 0.38), vec3(0.82, 0.96, 0.54), n_fine);
	}
	alb = mix(alb, coat_col, clamp(top_mask, 0.0, 0.92));

	// Sichtbare Hang-Einbettung & Kontaktschatten am unteren Felssockel (Ziel 09)
	float base_embed = (1.0 - smoothstep(-0.28, 0.36, v_local_y)) * smoothstep(-0.6, 0.5, -wn.y + 0.65);
	vec3 soil_skirt = vec3(0.20, 0.16, 0.11) * mix(0.85, 1.15, n_patch);
	alb = mix(alb, soil_skirt, base_embed * 0.46);
	alb *= mix(1.0, 0.58, base_embed * 0.72);

	// Regen-Naesse verdunkelt und erzeugt realistischen Nassglanz auf Wetterflaechen (Ziel 11)
	float wet_up = clamp(u_rain_wetness * mix(0.55, 1.0, smoothstep(0.10, 0.80, wn.y)), 0.0, 1.0);
	alb *= mix(1.0, 0.58, wet_up * 0.85);

	// Optionale Risse/Leuchtadern (Glimmer / Kristall / Futuro / Glut / Nachtglanz)
	if (em_str > 0.01) {
		float v1 = sin(wp.x * 6.3 + wp.z * 4.7 + sin(wp.y * 7.1) * 1.4);
		float v2 = cos(wp.y * 8.2 - wp.x * 5.1 + cos(wp.z * 6.4) * 1.2);
		float crack = 1.0 - smoothstep(0.0, 0.16, abs(v1 * 0.55 + v2 * 0.45));
		float vein_mask = is_inst ? crack * (0.35 + 0.65 * smoothstep(0.2, 0.8, nor.r)) : (clamp(v_inst_col.r, 0.0, 1.0) * crack * (0.45 + 0.55 * smoothstep(0.2, 0.8, nor.r)));
		if (is_inst && coat_type > 0.85) {
			vein_mask *= 0.45;
		}
		EMISSION = em_col * em_str * vein_mask;
	}

	ALBEDO = alb;
	NORMAL_MAP = normalize(nor);
	NORMAL_MAP_DEPTH = (cam_dist < 110.0) ? mix(1.38, 0.52, top_mask) : 0.0;
	float moss_rough = mix(base_rough, 0.96, top_mask * (1.0 - coat_metal));
	ROUGHNESS = clamp(mix(moss_rough, r_tex * 0.94 + 0.12, 0.44) * mix(1.0, 0.34, wet_up), 0.12, 0.98);
	METALLIC = coat_metal;
	SPECULAR = mix(0.24, 0.68, max(wet_up, coat_metal));
}
