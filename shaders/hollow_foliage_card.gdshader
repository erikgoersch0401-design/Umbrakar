shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D tex_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float u_wind_strength = 0.35;
uniform float u_rain_wetness = 0.0;
uniform float u_sway_scale = 0.14;
uniform float u_height_bias = 1.6;
uniform float u_alpha_cut = 0.36;
uniform vec3 u_tint : source_color = vec3(1.0, 1.0, 1.0);
uniform float u_anim_time = 0.0;
uniform vec3 u_sun_dir = vec3(0.3, 0.6, -0.7);
uniform float u_dusk_factor = 0.0;

varying float v_height;
varying vec3 v_vcol;
varying vec3 v_dome_world;
varying vec3 v_world_origin;

float _foliage_hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

void vertex() {
	v_height = clamp((VERTEX.y - u_height_bias) * 0.22, 0.0, 1.0);
	v_vcol = COLOR.rgb;
	vec3 world_origin = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	v_world_origin = world_origin;
	vec3 local_dome = normalize(vec3(VERTEX.x * 0.42, max(VERTEX.y, 0.62), VERTEX.z * 0.42));
	v_dome_world = normalize((MODEL_MATRIX * vec4(local_dome, 0.0)).xyz);
	float phase = u_anim_time * (1.25 + u_wind_strength * 2.0) + world_origin.x * 0.37 + world_origin.z * 0.29;
	float sway = (sin(phase) * 0.72 + cos(phase * 1.65 + VERTEX.y * 0.55) * 0.28) * u_sway_scale * (0.30 + u_wind_strength);
	VERTEX.x += sway * v_height;
	VERTEX.z += sway * 0.52 * v_height;
}

void fragment() {
	vec4 tex = texture(tex_albedo, UV);
	float root_ao = mix(0.66, 1.0, smoothstep(0.0, 0.65, 1.0 - UV.y));
	float hue_var = _foliage_hash21(floor(v_world_origin.xz * 0.5));
	vec3 var_tint = mix(vec3(0.90, 0.98, 0.88), vec3(1.08, 1.03, 0.88), hue_var);
	vec3 col = tex.rgb * u_tint * v_vcol * var_tint * root_ao * mix(1.0, 0.74, u_rain_wetness);

	// Sanfte Kugel-/Krone-Normalen gegen zu dunkle Baum-Unterseiten & Kreuzkarten-Kanten (Ziel 04, 05)
	vec3 dome_n = normalize(v_dome_world);
	vec3 dome_view = normalize((VIEW_MATRIX * vec4(dome_n, 0.0)).xyz);
	if (dot(NORMAL, dome_view) < 0.0) {
		dome_view = -dome_view;
	}
	NORMAL = normalize(mix(NORMAL, dome_view, 0.58));

	// Warmes Abend-Gegenlicht durch Laub & Farnwedel (Ziel 06, Ziel 13)
	float sun_side = smoothstep(-0.2, 0.85, dot(dome_n, normalize(u_sun_dir)));
	vec3 trans_tint = mix(vec3(0.46, 0.58, 0.26), vec3(0.88, 0.56, 0.22), u_dusk_factor * 0.78);

	ALBEDO = col;
	ALPHA = tex.a;
	ALPHA_SCISSOR_THRESHOLD = u_alpha_cut;
	ROUGHNESS = mix(0.68, 0.28, u_rain_wetness);
	METALLIC = 0.0;
	SPECULAR = mix(0.22, 0.48, u_rain_wetness);
	BACKLIGHT = col * trans_tint * mix(0.55, 1.15, 1.0 - UV.y) * mix(0.75, 1.25, sun_side);
}
