shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx, depth_prepass_alpha;

uniform sampler2D tex_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float u_wind_strength = 0.35;
uniform float u_rain_wetness = 0.0;
uniform float u_sway_scale = 0.14;
uniform float u_height_bias = 1.6;
uniform float u_alpha_cut = 0.36;
uniform vec3 u_tint : source_color = vec3(1.0, 1.0, 1.0);
uniform float u_anim_time = 0.0;

varying float v_height;
varying vec3 v_vcol;

void vertex() {
	v_height = clamp((VERTEX.y - u_height_bias) * 0.22, 0.0, 1.0);
	v_vcol = COLOR.rgb;
	vec3 world_origin = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float phase = u_anim_time * (1.25 + u_wind_strength * 2.0) + world_origin.x * 0.37 + world_origin.z * 0.29;
	float sway = (sin(phase) * 0.72 + cos(phase * 1.65 + VERTEX.y * 0.55) * 0.28) * u_sway_scale * (0.30 + u_wind_strength);
	VERTEX.x += sway * v_height;
	VERTEX.z += sway * 0.52 * v_height;
}

void fragment() {
	vec4 tex = texture(tex_albedo, UV);
	if (tex.a < u_alpha_cut) {
		discard;
	}
	vec3 col = tex.rgb * u_tint * v_vcol * mix(1.0, 0.74, u_rain_wetness);
	ALBEDO = col;
	ALPHA = tex.a;
	ALPHA_SCISSOR_THRESHOLD = u_alpha_cut;
	ROUGHNESS = mix(0.78, 0.36, u_rain_wetness);
	METALLIC = 0.0;
	SPECULAR = mix(0.18, 0.40, u_rain_wetness);
	BACKLIGHT = col * 0.28;
}
