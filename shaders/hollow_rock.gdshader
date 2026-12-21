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
varying vec3 v_vcol;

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
	vec3 blend = pow(abs(wn), vec3(4.0));
	blend /= max(blend.x + blend.y + blend.z, 0.0001);

	vec3 alb = sample_triplanar(tex_albedo, wp, blend, u_triplanar_scale) * u_tint;
	vec3 nor_macro = sample_triplanar(tex_normal, wp, blend, u_triplanar_scale);
	vec3 nor_micro = sample_triplanar(tex_normal, wp, blend, u_triplanar_scale * 2.6);
	vec3 nor = normalize(mix(nor_macro, nor_micro, 0.36));
	float r_tex = sample_triplanar(tex_rough, wp, blend, u_triplanar_scale).r;

	// Natuerliches Moos auf nach oben gerichteten Felsflaechen
	float moss_mask = smoothstep(0.54, 0.84, wn.y) * u_moss_amount;
	vec3 moss_col = sample_triplanar(tex_moss, wp, blend, u_triplanar_scale * 1.15) * vec3(0.68, 0.82, 0.56);
	alb = mix(alb, moss_col, moss_mask);

	// Regen-Naesse verdunkelt und erhoeht leichten Glanz
	alb *= mix(1.0, 0.64, u_rain_wetness * 0.8);

	// Optionale Hollow-Adern (Nachtglanz / Glutader): feine organische Risse statt Streifen!
	float v1 = sin(wp.x * 6.3 + wp.z * 4.7 + sin(wp.y * 7.1) * 1.4);
	float v2 = cos(wp.y * 8.2 - wp.x * 5.1 + cos(wp.z * 6.4) * 1.2);
	float crack = 1.0 - smoothstep(0.0, 0.14, abs(v1 * 0.55 + v2 * 0.45));
	float vein_mask = clamp(v_vcol.r, 0.0, 1.0) * crack * (0.45 + 0.55 * smoothstep(0.2, 0.8, nor.r));
	EMISSION = u_emissive_color * u_emissive_strength * vein_mask;

	ALBEDO = alb;
	NORMAL_MAP = normalize(nor);
	NORMAL_MAP_DEPTH = mix(1.32, 0.48, moss_mask);
	ROUGHNESS = clamp(mix(u_base_roughness, r_tex * 0.98 + 0.14, 0.55) * mix(1.0, 0.42, u_rain_wetness), 0.28, 0.98);
	METALLIC = 0.0;
	SPECULAR = mix(0.22, 0.54, u_rain_wetness);
}
