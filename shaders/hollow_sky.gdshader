shader_type sky;

uniform vec3 u_sky_top : source_color = vec3(0.12, 0.36, 0.64);
uniform vec3 u_sky_horizon : source_color = vec3(0.55, 0.71, 0.85);
uniform vec3 u_ground_horizon : source_color = vec3(0.42, 0.54, 0.64);
uniform vec3 u_ground_bottom : source_color = vec3(0.09, 0.17, 0.22);
uniform vec3 u_sun_dir = vec3(0.3, 0.6, -0.7);
uniform float u_cloud_density = 0.42;
uniform vec3 u_cloud_color : source_color = vec3(0.95, 0.96, 0.98);
uniform float u_day_factor = 1.0;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float val = 0.0;
	float amp = 0.5;
	for (int i = 0; i < 4; i++) {
		val += vnoise(p) * amp;
		p = p * 2.07 + vec2(13.1, 7.7);
		amp *= 0.5;
	}
	return val;
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	vec3 col;
	vec3 sky_col;
	float h = pow(clamp(max(dir.y, 0.0), 0.0, 1.0), 0.52);
	sky_col = mix(u_sky_horizon, u_sky_top, h);

	// Weiche Sonnenscheibe & warmer Halo
	float sun_dot = max(dot(dir, normalize(u_sun_dir)), 0.0);
	float halo = pow(sun_dot, 24.0) * 0.28 * u_day_factor * smoothstep(-0.04, 0.06, dir.y);
	float disc = smoothstep(0.9985, 0.9994, sun_dot) * 1.45 * u_day_factor * smoothstep(-0.01, 0.02, dir.y);
	sky_col += vec3(1.0, 0.93, 0.80) * (halo + disc);

	// Sanfte ziehende Wolken (nur ueber dem Horizont, kein Streifen-Artefakt)
	if (dir.y > 0.03) {
		vec2 cloud_uv = dir.xz / (dir.y + 0.24) * 1.15 + vec2(TIME * 0.008, TIME * 0.004);
		float n1 = fbm(cloud_uv);
		float n2 = fbm(cloud_uv * 2.1 - vec2(TIME * 0.005, -TIME * 0.003));
		float c_shape = mix(n1, n2, 0.35);
		float thresh = mix(0.62, 0.34, clamp(u_cloud_density, 0.0, 1.0));
		float cloud_alpha = smoothstep(thresh, thresh + 0.22, c_shape);
		cloud_alpha *= smoothstep(0.03, 0.22, dir.y);
		float shade = mix(0.76, 1.0, smoothstep(0.35, 0.78, n2));
		vec3 c_col = u_cloud_color * shade;
		sky_col = mix(sky_col, c_col, cloud_alpha * mix(0.45, 0.82, u_day_factor));
	}

	float gh = pow(clamp(max(-dir.y, 0.0), 0.0, 1.0), 0.55);
	vec3 ground_col = mix(u_sky_horizon, u_ground_bottom, gh * 0.88);
	float horizon_blend = smoothstep(-0.08, 0.02, dir.y);
	col = mix(ground_col, sky_col, horizon_blend);
	COLOR = col;
}
