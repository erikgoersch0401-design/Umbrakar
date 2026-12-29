shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform float u_wind_strength = 0.35;
uniform float u_rain_wetness = 0.0;
uniform float u_sway_scale = 0.16;
uniform float u_height_bias = 1.5;
uniform float u_anim_time = 0.0;
uniform float u_dusk_factor = 0.0;

varying vec3 v_col;
varying float v_height;

void vertex() {
	v_col = COLOR.rgb;
	v_height = clamp((VERTEX.y - u_height_bias) * 0.25, 0.0, 1.0);
	vec3 world_origin = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float phase = u_anim_time * (1.35 + u_wind_strength * 2.1) + world_origin.x * 0.37 + world_origin.z * 0.29;
	float sway = (sin(phase) * 0.7 + cos(phase * 1.7 + VERTEX.y * 0.6) * 0.3) * u_sway_scale * (0.35 + u_wind_strength);
	VERTEX.x += sway * v_height;
	VERTEX.z += sway * 0.55 * v_height;
}

void fragment() {
	// Pro-Instanz Farbvariation via COLOR, Wurzel-AO & dezente Verdunklung bei Regen
	float root_ao = mix(0.62, 1.0, v_height);
	vec3 col = v_col * root_ao * mix(1.0, 0.74, u_rain_wetness);
	vec3 trans_tint = mix(vec3(0.42, 0.54, 0.25), vec3(0.84, 0.54, 0.22), u_dusk_factor * 0.75);
	ALBEDO = col;
	ROUGHNESS = mix(0.70, 0.30, u_rain_wetness);
	METALLIC = 0.0;
	SPECULAR = mix(0.22, 0.48, u_rain_wetness);
	BACKLIGHT = col * trans_tint * mix(0.55, 1.05, v_height);
}
