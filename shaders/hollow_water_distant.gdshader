shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, specular_schlick_ggx;

// Leichtgewichtiger Fernwasser-Shader (OHNE hint_screen_texture / hint_depth_texture!)
// Spart den teuren Fullscreen-Depth/Color-Copy-Pass auf Forward+ fuer den fernen Ozean.
uniform sampler2D tex_water_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_normal_a : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_normal_b : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

uniform vec3 u_shallow_color : source_color = vec3(0.03, 0.26, 0.30);
uniform vec3 u_deep_color : source_color = vec3(0.010, 0.052, 0.120);
uniform vec3 u_sky_reflect : source_color = vec3(0.45, 0.66, 0.84);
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

	float wind_t = mix(0.65, 1.45, clamp(u_wind_strength, 0.0, 1.0));
	float cam_dist = length(VERTEX);
	float ripple_fade = 1.0 - smoothstep(140.0, 620.0, cam_dist);

	vec2 uv_a = v_world_pos.xz * 0.026 + vec2(u_anim_time * 0.012, u_anim_time * 0.007) * wind_t;
	vec3 n_a = texture(tex_normal_a, uv_a).rgb * 2.0 - 1.0;
	vec3 n_b = (ripple_fade > 0.05)
		? (texture(tex_normal_b, v_world_pos.xz * 0.048 + vec2(-u_anim_time * 0.009, u_anim_time * 0.013) * wind_t).rgb * 2.0 - 1.0)
		: vec3(0.0, 0.0, 1.0);
	vec3 n_blend = normalize(vec3((n_a.x + n_b.x) * 0.45, (n_a.y + n_b.y) * 0.45, 1.0));
	NORMAL_MAP = normalize(mix(vec3(0.5, 0.5, 1.0), n_blend * 0.5 + 0.5, mix(0.18, 0.65, ripple_fade)));
	NORMAL_MAP_DEPTH = mix(0.18, 0.50, ripple_fade);

	vec3 alb_tex = texture(tex_water_albedo, v_world_pos.xz * 0.020 + vec2(u_anim_time * 0.006, 0.0)).rgb;
	vec3 base_col = mix(u_shallow_color, u_deep_color, 0.82);
	vec3 water_col = mix(base_col, base_col * (0.58 + alb_tex * 1.95) + alb_tex * 0.12, 0.55);

	float ndv = clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	float fresnel = 0.02 + 0.98 * pow(1.0 - ndv, 4.2);
	water_col = mix(water_col, u_sky_reflect, clamp(0.12 + fresnel * 0.62, 0.0, 0.72));

	float horizon_fade = (u_is_distant > 0.5) ? (1.0 - smoothstep(1450.0, 2360.0, cam_dist)) : 1.0;
	ALBEDO = water_col;
	EMISSION = u_shallow_color * max(u_emissive_boost, 0.0);
	ALPHA = (u_is_distant > 0.5 ? 0.93 : 0.88) * distant_fade * horizon_fade;
	ROUGHNESS = mix(0.12, 0.06, ripple_fade);
	METALLIC = 0.04;
	SPECULAR = 0.75;
}
