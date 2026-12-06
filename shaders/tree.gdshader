shader_type spatial;
render_mode world_vertex_coords, cull_back;

// 远景树木：树冠随风轻摆
#include "res://shaders/wind.gdshaderinc"

uniform sampler2D detail_tex : filter_linear_mipmap, repeat_enable;
uniform vec3 col_leaf_a : source_color = vec3(0.22, 0.33, 0.145);
uniform vec3 col_leaf_b : source_color = vec3(0.39, 0.47, 0.21);
uniform vec3 col_trunk : source_color = vec3(0.33, 0.245, 0.17);

varying float v_cs;
varying float v_rand;
varying vec4 v_col;
varying vec3 v_wpos;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	float hgt = max(VERTEX.y - origin.y, 0.0);
	float g = gust_field(origin.xz);
	float t = g_wind_time;
	float ph = INSTANCE_CUSTOM.x * 6.2832;
	float sway = sin(t * 1.3 + ph) * 0.6 + sin(t * 2.9 + ph * 1.7) * 0.4;
	float k = (0.012 + 0.03 * g) * (0.6 + 0.4 * sway);
	VERTEX.xz += g_wind_dir * (k * hgt * hgt * 0.35);
	VERTEX.y += COLOR.r * sin(t * 6.0 + VERTEX.x * 2.0 + VERTEX.z * 2.0 + ph) * 0.03 * (0.3 + g);
	NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), 0.35 * COLOR.r));
	v_rand = INSTANCE_CUSTOM.y;
	v_col = COLOR;
	v_wpos = VERTEX;
}

void fragment() {
	float leaf = v_col.r;
	vec3 c = mix(to_lin(col_trunk), mix(to_lin(col_leaf_a), to_lin(col_leaf_b), v_rand), leaf);
	// 叶片斑驳：用噪声扰动法线与明暗
	vec2 lf = texture(detail_tex, v_wpos.xy / 2.3 + v_wpos.z * 0.37).rg - 0.5;
	vec2 lg = texture(detail_tex, v_wpos.zy / 1.1 + v_wpos.x * 0.53).gb - 0.5;
	c *= (0.72 + 0.5 * v_col.g) * (1.0 + 0.45 * lf.x * v_col.r);
	ALBEDO = albedo_out(c);
	ROUGHNESS = 0.85;
	SPECULAR = 0.15;
	vec3 wn = normalize(NORMAL + vec3(lf.x + lg.x * 0.6, lf.y * 0.5, lg.y + lf.y * 0.6) * 0.9 * v_col.r);
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	AO = mix(0.5, 1.0, v_col.b);
	v_cs = cloud_shadow(v_wpos);
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float wrap = clamp(ndl * 0.75 + 0.25, 0.0, 1.0);
	vec3 lc = LIGHT_COLOR / PI * ATTENUATION * v_cs;
	DIFFUSE_LIGHT += ALBEDO * wrap * lc;
	// 逆光时叶片透亮
	float back = pow(clamp(dot(VIEW, -LIGHT), 0.0, 1.0), 2.0);
	DIFFUSE_LIGHT += ALBEDO * vec3(1.0, 1.0, 0.6) * back * 0.35 * v_col.r * lc;
}
