extends RefCounted
## 运行时生成的噪声纹理（可平铺、带 mipmap），供风场 / 地表 / 冠层 / 云使用。

static func _img(seed_v: int, freq: float, octaves: int, size: int, gain: float = 0.5) -> Image:
	var n := FastNoiseLite.new()
	n.seed = seed_v
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = freq
	n.fractal_type = FastNoiseLite.FRACTAL_FBM
	n.fractal_octaves = octaves
	n.fractal_gain = gain
	n.fractal_lacunarity = 2.0
	return n.get_seamless_image(size, size)

static func _cell(seed_v: int, freq: float, size: int, ret: int) -> Image:
	var n := FastNoiseLite.new()
	n.seed = seed_v
	n.noise_type = FastNoiseLite.TYPE_CELLULAR
	n.frequency = freq
	n.cellular_distance_function = FastNoiseLite.DISTANCE_EUCLIDEAN
	n.cellular_return_type = ret
	n.cellular_jitter = 1.0
	return n.get_seamless_image(size, size)

## chans: [[Image, mode], ...] x4；mode 0 原值，1 反相，2 反相并拉伸对比
static func pack_rgba(size: int, chans: Array) -> ImageTexture:
	var d0: PackedByteArray = (chans[0][0] as Image).get_data()
	var d1: PackedByteArray = (chans[1][0] as Image).get_data()
	var d2: PackedByteArray = (chans[2][0] as Image).get_data()
	var d3: PackedByteArray = (chans[3][0] as Image).get_data()
	var m0: int = chans[0][1]
	var m1: int = chans[1][1]
	var m2: int = chans[2][1]
	var m3: int = chans[3][1]
	var out := PackedByteArray()
	out.resize(size * size * 4)
	var total := size * size
	for i in total:
		var o := i * 4
		var v0 := d0[i]
		if m0 == 1:
			v0 = 255 - v0
		elif m0 == 2:
			v0 = clampi(int(float(255 - v0) * 1.7) - 40, 0, 255)
		var v1 := d1[i]
		if m1 == 1:
			v1 = 255 - v1
		elif m1 == 2:
			v1 = clampi(int(float(255 - v1) * 1.7) - 40, 0, 255)
		var v2 := d2[i]
		if m2 == 1:
			v2 = 255 - v2
		elif m2 == 2:
			v2 = clampi(int(float(255 - v2) * 1.7) - 40, 0, 255)
		var v3 := d3[i]
		if m3 == 1:
			v3 = 255 - v3
		elif m3 == 2:
			v3 = clampi(int(float(255 - v3) * 1.7) - 40, 0, 255)
		out[o] = v0
		out[o + 1] = v1
		out[o + 2] = v2
		out[o + 3] = v3
	var img := Image.create_from_data(size, size, false, Image.FORMAT_RGBA8, out)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

static func build_all() -> Dictionary:
	var s := 256
	var c := 512
	var t0 := Time.get_ticks_msec()
	var wind := pack_rgba(s, [
		[_img(11, 1.0 / 52.0, 3, s), 0],   # r 阵风带
		[_img(12, 1.0 / 110.0, 2, s), 0],  # g 大尺度包络 / 扭曲
		[_img(13, 1.0 / 20.0, 3, s), 0],   # b 细节
		[_img(14, 1.0 / 64.0, 4, s), 0],
	])
	var detail := pack_rgba(s, [
		[_img(21, 1.0 / 64.0, 4, s), 0],
		[_img(22, 1.0 / 20.0, 3, s), 0],
		[_cell(23, 1.0 / 12.0, s, FastNoiseLite.RETURN_DISTANCE), 0],
		[_img(24, 1.0 / 128.0, 3, s), 0],
	])
	var canopy := pack_rgba(s, [
		[_cell(31, 1.0 / 10.5, s, FastNoiseLite.RETURN_DISTANCE), 2],  # r 麦丛隆起
		[_cell(31, 1.0 / 10.5, s, FastNoiseLite.RETURN_CELL_VALUE), 0],  # g 每丛随机
		[_img(32, 1.0 / 14.0, 3, s), 0],
		[_img(33, 1.0 / 40.0, 3, s), 0],
	])
	var cloud := pack_rgba(c, [
		[_img(41, 1.0 / 128.0, 5, c, 0.55), 0],
		[_img(42, 1.0 / 50.0, 4, c, 0.55), 0],
		[_img(43, 1.0 / 256.0, 3, c), 0],
		[_img(44, 1.0 / 90.0, 4, c), 0],
	])
	print("[MaiLang] 纹理生成 %d ms" % (Time.get_ticks_msec() - t0))
	return {"wind": wind, "detail": detail, "canopy": canopy, "cloud": cloud}
