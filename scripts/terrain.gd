extends RefCounted
## 地形数据：山脊线、山坡剖面、起伏与分区掩码。
## 坐标系：X 沿山脊，+Z 为下坡方向，Y 向上，单位米。

const FIELD_HALF_LEN := 150.0   # 麦田沿山脊的半长（总长约 300 m）
const SLOPE_DEPTH := 100.0      # 山脊到山脚的水平距离
const RIDGE_HEIGHT := 30.0      # 山脊相对谷地的高度

var n_mid := FastNoiseLite.new()
var n_small := FastNoiseLite.new()
var n_edge := FastNoiseLite.new()
var n_far := FastNoiseLite.new()

func _init() -> void:
	n_mid.seed = 7
	n_mid.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n_mid.frequency = 1.0 / 40.0
	n_mid.fractal_type = FastNoiseLite.FRACTAL_FBM
	n_mid.fractal_octaves = 2
	n_small.seed = 23
	n_small.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n_small.frequency = 1.0 / 8.0
	n_small.fractal_type = FastNoiseLite.FRACTAL_FBM
	n_small.fractal_octaves = 2
	n_edge.seed = 91
	n_edge.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n_edge.frequency = 1.0 / 13.0
	n_edge.fractal_type = FastNoiseLite.FRACTAL_FBM
	n_edge.fractal_octaves = 2
	n_far.seed = 404
	n_far.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n_far.frequency = 1.0 / 2600.0
	n_far.fractal_type = FastNoiseLite.FRACTAL_FBM
	n_far.fractal_octaves = 4
	n_far.fractal_gain = 0.5

## 山脊线的 z 坐标（山脊线本身有弯曲）
func ridge_z(x: float) -> float:
	return 7.0 * sin(x * 0.0125 + 0.6) + 2.6 * sin(x * 0.043 + 2.1)

## 山脊线的高度
func ridge_h(x: float) -> float:
	return RIDGE_HEIGHT + 2.0 * sin(x * 0.0105 + 1.0) + 0.8 * sin(x * 0.039 + 0.3)

## 山脊到山脚的水平距离（各处略有出入）
func slope_depth(x: float) -> float:
	return SLOPE_DEPTH + 5.0 * sin(x * 0.021 + 1.0) + 2.5 * sin(x * 0.047 + 0.2)

## 山脊到山脚的落差
func slope_drop(x: float) -> float:
	return 29.0 + 2.4 * sin(x * 0.016 + 0.4) + 1.0 * sin(x * 0.05 + 1.7)

## 坡面剖面：u = 距山脊的水平距离 / 山脊到山脚的水平距离（0..1），
## 返回落差占山脊到山脚总落差的比例（0..1）。
## 凹形坡：山脊附近最陡，越往山脚越缓，到山脚处与谷地相接；
## 这样站在山脊上往下看，整个坡面都落在视线之内。
const PROFILE_P := 2.6     # 凹度：越大则山脊附近越陡、山脚越缓
const PROFILE_US := 0.006  # 山脊线磨圆的尺度（占坡长的比例）
const PROFILE_S0 := 0.3    # 山脊线处的初始坡度（相对平均坡度）

static func slope_profile(u: float) -> float:
	var a := (1.0 - PROFILE_US * PROFILE_S0) / (1.0 - PROFILE_US * PROFILE_P)
	var b := PROFILE_US * (a * PROFILE_P - PROFILE_S0)
	return a * (1.0 - pow(1.0 - u, PROFILE_P)) - b * (1.0 - exp(-u / PROFILE_US))

## 谷地基准高度（不含起伏与远山）
func valley_base(x: float, z: float) -> float:
	var d := z - ridge_z(x)
	var dep := slope_depth(x)
	return ridge_h(x) - slope_drop(x) - maxf(d - dep, 0.0) * 0.03

## 河道的中心线与水面高度
func river_z(x: float) -> float:
	return 330.0 + 45.0 * sin(x / 170.0) + 20.0 * sin(x / 61.0 + 1.0)

func river_level(x: float) -> float:
	return valley_base(x, river_z(x)) - 0.6

func height(x: float, z: float) -> float:
	var d := z - ridge_z(x)
	var hr := ridge_h(x)
	var hd := slope_drop(x)
	var base: float
	if d >= 0.0:
		var dep := slope_depth(x)
		var u := d / dep
		if u <= 1.0:
			# 凹形坡：山脊附近陡、山脚附近缓
			base = hr - hd * slope_profile(u)
		else:
			base = hr - hd - (d - dep) * 0.03
	else:
		# 山脊背面
		base = hr + 0.07 * d - 0.004 * d * d
	# 坡面起伏
	var env := smoothstep(1.2, 20.0, absf(d))
	base += n_mid.get_noise_2d(x, z) * 1.6 * env
	base += n_small.get_noise_2d(x, z) * 0.14 * env
	# 河床：沿河道下切
	var dr := absf(z - river_z(x))
	if dr < 14.0:
		base = lerpf(base, river_level(x) - 1.0, smoothstep(14.0, 5.0, dr))
	# 远处的群山
	var r := sqrt(x * x + (z - 100.0) * (z - 100.0))
	if r > 650.0:
		var m := smoothstep(650.0, 3800.0, r)
		var ridge := clampf(n_far.get_noise_2d(x, z) * 0.5 + 0.5, 0.0, 1.0)
		base += (pow(ridge, 1.5) * 780.0 + 30.0) * m
	return base

## 麦田掩码 0..1
func wheat_mask(x: float, z: float) -> float:
	var d := z - ridge_z(x)
	var top := 1.5 + 0.3 * n_edge.get_noise_2d(x, 0.0)
	var bot := slope_depth(x) + 4.0 + 3.0 * n_edge.get_noise_2d(x, 50.0)
	var ex := FIELD_HALF_LEN + 5.0 * n_edge.get_noise_2d(z, 100.0)
	var a := smoothstep(top - 0.2, top + 0.35, d) * (1.0 - smoothstep(bot - 1.0, bot + 1.0, d))
	var b := 1.0 - smoothstep(ex - 0.8, ex + 0.8, absf(x))
	return a * b

## 山脊小路掩码 0..1
func path_mask(x: float, z: float) -> float:
	var d := z - ridge_z(x)
	var w := 0.72 + 0.18 * n_edge.get_noise_2d(x * 2.3, 7.0)
	return 1.0 - smoothstep(w - 0.22, w + 0.22, absf(d - 0.1))

## 山脚外谷地田野掩码 0..1
func valley_mask(x: float, z: float) -> float:
	var d := z - ridge_z(x)
	var dep := slope_depth(x)
	return smoothstep(dep + 1.5, dep + 9.0, d)

## 远山掩码 0..1
func far_mask(x: float, z: float) -> float:
	var r := sqrt(x * x + (z - 100.0) * (z - 100.0))
	return smoothstep(520.0, 1500.0, r)
