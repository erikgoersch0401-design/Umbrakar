shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, specular_schlick_ggx;

// Leichtgewichtiger Fernwasser-Shader (OHNE hint_screen_texture / hint_depth_texture!)
// Spart den teuren Fullscreen-Depth/Color-Copy-Pass auf Forward+ fuer den fernen Ozean.
uniform sampler2D tex_water_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_normal_a : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_normal_b : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

uniform vec3 u_shallow_color : source_color = vec3(0.05, 0.34, 0.36);
uniform vec3 u_deep_color : source_color = vec3(0.012, 0.058, 0.132);
uniform vec3 u_sky_reflect : source_color = vec3(0.45, 0.66, 0.84);
uniform vec3 u_sky_horizon : source_color = vec3(0.68, 0.80, 0.92);
uniform vec3 u_aerial_color : source_color = vec3(0.44, 0.60, 0.77);
uniform vec3 u_sun_dir = vec3(0.3, 0.6, -0.7);
uniform float u_dusk_factor = 0.0;
uniform float u_wind_strength = 0.35;
uniform float u_emissive_boost = 0.0;
uniform float u_is_distant = 1.0;
uniform vec2 u_ocean_center = vec2(0.0, 0.0);
uniform float u_ocean_inner_radius = 80.0;
uniform float u_use_chunk_mask = 0.0;
uniform sampler2D u_loaded_chunk_mask : filter_nearest, repeat_disable;
uniform vec2 u_mask_origin_chunk = vec2(0.0, 0.0);
uniform float u_mask_size = 128.0;
uniform float u_anim_time = 0.0;

varying vec3 v_world_pos;
varying float v_depth;
varying vec2 v_flow;
varying float v_flow_strength;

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
	v_depth = mix(max(0.0, COLOR.r * 16.0), 16.0, u_is_distant);
	float flow_ok = step(0.01, COLOR.g) * step(COLOR.g, 0.99) * step(0.01, COLOR.b) * step(COLOR.b, 0.99) * step(COLOR.a, 0.98) * (1.0 - u_is_distant);
	v_flow = ((COLOR.gb - vec2(0.5)) / 0.45) * flow_ok;
	v_flow_strength = clamp(COLOR.a, 0.0, 0.95) * flow_ok;
}

void fragment() {
	float distant_fade = 1.0;
	if (u_is_distant > 0.5) {
		if (u_use_chunk_mask > 0.5) {
			float l0 = _chunk_loaded_at(v_world_pos.xz + vec2(-4.0, -4.0));
			float l1 = _chunk_loaded_at(v_world_pos.xz + vec2(4.0, -4.0));
			float l2 = _chunk_loaded_at(v_world_pos.xz + vec2(-4.0, 4.0));
			float l3 = _chunk_loaded_at(v_world_pos.xz + vec2(4.0, 4.0));
			if (min(min(l0, l1), min(l2, l3)) > 0.5) {
				discard;
			}
		} else {
			float dist_xz = length(v_world_pos.xz - u_ocean_center);
			if (dist_xz < u_ocean_inner_radius - 4.0) {
				discard;
			}
			distant_fade = smoothstep(u_ocean_inner_radius - 4.0, u_ocean_inner_radius + 14.0, dist_xz);
		}
	}

	float wind_t = mix(0.65, 1.40, clamp(u_wind_strength, 0.0, 1.0));
	float cam_dist = length(VERTEX);
	float ripple_fade = 1.0 - smoothstep(55.0, 380.0, cam_dist);
	float flow_s = clamp(v_flow_strength, 0.0, 1.0);
	float fp0 = fract(u_anim_time * 0.24);
	float f_off_scale = fp0 * 1.10 * flow_s;
	vec2 f_off0 = v_flow * f_off_scale;

	vec2 uv_a = v_world_pos.xz * 0.032 + vec2(u_anim_time * 0.013, u_anim_time * 0.008) * wind_t - f_off0;
	vec3 n_a = texture(tex_normal_a, uv_a).rgb * 2.0 - 1.0;
	vec3 n_b = (ripple_fade > 0.04)
		? (texture(tex_normal_b, v_world_pos.xz * 0.056 + vec2(-u_anim_time * 0.010, u_anim_time * 0.015) * wind_t - f_off0 * 1.35).rgb * 2.0 - 1.0)
		: vec3(0.0, 0.0, 1.0);
	vec3 n_blend = normalize(vec3((n_a.x + n_b.x) * 0.50, (n_a.y + n_b.y) * 0.50, 1.0));
	// Direkte Welt-Normal-Stoerung: funktioniert auf PlaneMesh (DistantOcean) & RegionWater exakt identisch zu LOD-0!
	float n_amp = mix(0.08, 0.28 + flow_s * 0.08, ripple_fade);
	vec3 wave_n_w = normalize(vec3(n_blend.x * n_amp, 1.0, n_blend.y * n_amp));
	NORMAL = normalize((VIEW_MATRIX * vec4(wave_n_w, 0.0)).xyz);

	// Identische physikalische Beer-Lambert-Weglänge entlang des Sehstrahls (v_depth / cos(theta)) -> 0 Naht zu LOD-0!
	vec3 alb_tex = texture(tex_water_albedo, v_world_pos.xz * 0.024 + vec2(u_anim_time * 0.008, u_anim_time * 0.005) * wind_t - f_off0 * 0.7).rgb;
	vec3 up_view = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	float view_cos = clamp(abs(dot(up_view, VIEW)), 0.24, 1.0);
	float optical_depth = v_depth / view_cos;
	float depth_t = (u_is_distant > 0.5) ? 0.95 : clamp(1.0 - exp(-optical_depth * 0.34), 0.0, 1.0);
	vec3 base_col = mix(u_shallow_color, u_deep_color, depth_t);
	vec3 water_col = mix(base_col, base_col * (0.74 + alb_tex * 0.84), 0.36);

	float ndv = clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	float fresnel = 0.02 + 0.98 * pow(1.0 - ndv, 4.4);
	vec3 refl_tint = mix(u_sky_reflect * 0.82, mix(u_sky_reflect, vec3(1.0, 0.68, 0.42), 0.42), u_dusk_factor);
	water_col = mix(water_col, refl_tint, clamp(0.02 + fresnel * 0.46, 0.0, 0.50));

	// Harmonischer Sonnen-Glanz auch im Mittel-/Fernwasser (ohne Moire dank Distanz-Daempfung)
	vec3 world_view = normalize(CAMERA_POSITION_WORLD - v_world_pos);
	vec3 sun_h = normalize(normalize(u_sun_dir) + world_view);
	float sun_spec = pow(max(dot(wave_n_w, sun_h), 0.0), mix(130.0, 62.0, u_dusk_factor)) * smoothstep(0.02, 0.25, u_sun_dir.y);
	vec3 spec_col = mix(vec3(0.95, 0.98, 1.0), vec3(1.0, 0.70, 0.38), u_dusk_factor);
	water_col += spec_col * sun_spec * mix(0.28, 0.56, u_dusk_factor) * (0.30 + 0.70 * ripple_fade);

	// Sanfter Uferschaum auf Regional-Wasser (LOD 1/2) fuer nahtlose Uferlinien
	float foam_mask = 0.0;
	if (u_is_distant < 0.5 && v_depth < 0.65 && cam_dist < 360.0) {
		float shore_band = smoothstep(0.01, 0.08, v_depth) * (1.0 - smoothstep(0.18, 0.58, v_depth));
		foam_mask = shore_band * 0.42 * ripple_fade;
		vec3 foam_col = mix(vec3(0.86, 0.92, 0.95), vec3(0.95, 0.84, 0.76), u_dusk_factor * 0.45);
		water_col = mix(water_col, foam_col, foam_mask);
	}

	// Identische blaue Luftperspektive wie hollow_horizon.gdshader ab 420 m
	if (cam_dist > 420.0) {
		float haze_t = smoothstep(420.0, 2280.0, cam_dist);
		vec3 haze_col = mix(u_aerial_color, u_sky_horizon, smoothstep(950.0, 2320.0, cam_dist) * 0.65);
		water_col = mix(water_col, haze_col, clamp(haze_t * 0.66, 0.0, 0.74));
	}

	float shore_alpha = (u_is_distant > 0.5) ? 1.0 : smoothstep(0.0, 0.25, v_depth);
	float local_alpha = mix(0.68, 0.96, depth_t) * mix(0.62, 1.0, shore_alpha);
	float horizon_fade = (u_is_distant > 0.5) ? (1.0 - smoothstep(1450.0, 2360.0, cam_dist)) : 1.0;

	ALBEDO = water_col;
	EMISSION = u_shallow_color * max(u_emissive_boost, 0.0);
	ALPHA = (u_is_distant > 0.5 ? 0.95 : clamp(local_alpha + fresnel * 0.20 * shore_alpha + foam_mask * 0.18, 0.44, 0.97)) * distant_fade * horizon_fade;
	ROUGHNESS = mix(mix(0.06, 0.16, (1.0 - ripple_fade) * 0.75 + (n_a.y * 0.5 + 0.5) * 0.25), 0.46, foam_mask);
	METALLIC = 0.02;
	SPECULAR = 0.62;
}
