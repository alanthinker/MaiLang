// ===== 云层（天空与云影共用同一套映射） =====
global uniform vec4 g_cloud;   // x: 覆盖阈值(越小云越多)  y: 云影强度  z: 云时间  w: 预留
global uniform vec2 g_wind_dir;
uniform sampler2D cloud_tex : filter_linear_mipmap, repeat_enable;

const float CLOUD_ALT = 1800.0;
const float CLOUD_SPEED = 13.0;

float cloud_density(vec2 cp) {
	float n = textureLod(cloud_tex, cp / 12000.0, 0.0).r;
	float n2 = textureLod(cloud_tex, cp / 4100.0 + vec2(0.31, 0.17), 0.0).g;
	return n * 0.7 + n2 * 0.3;
}
