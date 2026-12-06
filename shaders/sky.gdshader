shader_type sky;

// 天空：大气渐变 + 太阳 + 随风飘移的积云（与地面云影同一套云层）
#include "res://shaders/cloud.gdshaderinc"

global uniform vec3 g_sun_dir;
uniform vec3 col_zenith : source_color = vec3(0.12, 0.30, 0.68);
uniform vec3 col_horizon : source_color = vec3(0.68, 0.78, 0.88);
uniform vec3 col_haze_warm : source_color = vec3(1.0, 0.80, 0.56);
uniform vec3 col_ground : source_color = vec3(0.42, 0.46, 0.42);

const float EARTH_R = 6371000.0;

void sky() {
	vec3 dir = normalize(EYEDIR);
	float sd = dot(dir, g_sun_dir);
	float y = dir.y;
	float hz = pow(1.0 - clamp(y, 0.0, 1.0), 7.0);
	vec3 col = mix(col_zenith, col_horizon, hz);

	float sun_low = 1.0 - clamp(g_sun_dir.y / 0.6, 0.0, 1.0);
	float halo = pow(max(sd, 0.0), 5.0);
	col = mix(col, col_haze_warm, clamp(halo * (0.35 + 0.5 * sun_low), 0.0, 0.85) * (0.35 + 0.65 * hz));

	vec3 sun_col = vec3(1.0, 0.86, 0.64);
	float disc = smoothstep(0.99965, 0.99985, sd);
	col += sun_col * (disc * 40.0 + pow(max(sd, 0.0), 700.0) * 2.0 + pow(max(sd, 0.0), 40.0) * 0.35);

	if (y > -0.01) {
		float se = max(y, 0.0);
		float dist = sqrt(EARTH_R * EARTH_R * se * se + 2.0 * EARTH_R * CLOUD_ALT + CLOUD_ALT * CLOUD_ALT) - EARTH_R * se;
		vec2 cp = POSITION.xz + dir.xz * dist + g_wind_dir * (g_cloud.z * CLOUD_SPEED);
		float d = cloud_density(cp);
		float cov = g_cloud.x;
		float a = smoothstep(cov, cov + 0.15, d);
		if (a > 0.001) {
			vec2 sdir = normalize(g_sun_dir.xz + vec2(1e-4, 0.0));
			float d2 = cloud_density(cp + sdir * 420.0);
			float shade = clamp((d - d2) * 3.0 + 0.55, 0.0, 1.0);
			float thick = smoothstep(cov, cov + 0.5, d);
			vec3 lit = vec3(1.0, 0.95, 0.86) * 1.35;
			vec3 dark = vec3(0.50, 0.55, 0.66);
			vec3 cc = mix(dark, lit, shade * (1.0 - 0.45 * thick));
			cc += sun_col * pow(max(sd, 0.0), 12.0) * (1.0 - thick) * 1.2;
			float fade = smoothstep(0.0, 0.16, y);
			col = mix(col, cc, a * fade * 0.92);
		}
	}
	if (y < 0.0) {
		col = mix(col, col_ground, smoothstep(0.0, -0.12, y));
	}
	COLOR = col;
}
