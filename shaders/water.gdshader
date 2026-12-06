shader_type spatial;
render_mode world_vertex_coords, cull_back;

// 谷底的河流：反射天空，带随风流动的细波
#include "res://shaders/wind.gdshaderinc"

uniform sampler2D detail_tex : filter_linear_mipmap, repeat_enable;
varying vec3 v_wpos;

void vertex() {
	v_wpos = VERTEX;
}

void fragment() {
	vec2 p = v_wpos.xz;
	float t = g_wind_time;
	vec2 n1 = texture(detail_tex, p / 7.0 + vec2(t * 0.05, t * 0.02)).rg - 0.5;
	vec2 n2 = texture(detail_tex, p / 2.3 - vec2(t * 0.07, t * 0.04)).gb - 0.5;
	vec3 wn = normalize(vec3((n1.x + n2.x * 0.6) * 0.30, 1.0, (n1.y + n2.y * 0.6) * 0.30));
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	ALBEDO = albedo_out(vec3(0.025, 0.06, 0.07));
	ROUGHNESS = 0.07;
	METALLIC = 0.0;
	SPECULAR = 0.8;
}
