extends Node3D
## 远景：谷底的河流、树木与村庄。

const Terrain = preload("res://scripts/terrain.gd")

var terrain: Terrain
var tex: Dictionary

func setup(t: Terrain, tex_d: Dictionary) -> void:
	terrain = t
	tex = tex_d
	_build_river()
	_build_trees()
	_build_village()

func _mesh(v: PackedVector3Array, nrm: PackedVector3Array, uv: PackedVector2Array, col: PackedColorArray, idx: PackedInt32Array) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = nrm
	if not uv.is_empty():
		arrays[Mesh.ARRAY_TEX_UV] = uv
	if not col.is_empty():
		arrays[Mesh.ARRAY_COLOR] = col
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

func _build_river() -> void:
	var v := PackedVector3Array()
	var nrm := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	var half := 22.0
	var x := -640.0
	var i := 0
	while x <= 640.0:
		var zc := terrain.river_z(x)
		var lv := terrain.river_level(x)
		v.append(Vector3(x, lv, zc - half))
		v.append(Vector3(x, lv, zc + half))
		nrm.append(Vector3.UP)
		nrm.append(Vector3.UP)
		uv.append(Vector2(x, 0.0))
		uv.append(Vector2(x, 1.0))
		if i > 0:
			var a := (i - 1) * 2
			idx.append(a)
			idx.append(a + 2)
			idx.append(a + 1)
			idx.append(a + 1)
			idx.append(a + 2)
			idx.append(a + 3)
		x += 8.0
		i += 1
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/water.gdshader")
	mat.set_shader_parameter("wind_tex", tex.wind)
	mat.set_shader_parameter("cloud_tex", tex.cloud)
	mat.set_shader_parameter("detail_tex", tex.detail)
	var mi := MeshInstance3D.new()
	mi.mesh = _mesh(v, nrm, uv, PackedColorArray(), idx)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func _build_trees() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 90210
	var broad: Array[Transform3D] = []
	var tall: Array[Transform3D] = []
	var customs: Array[Color] = []
	var customs2: Array[Color] = []
	# 谷地：河岸、田埂、成片树林
	for i in 5600:
		var x := rng.randf_range(-640.0, 640.0)
		var z := rng.randf_range(100.0, 600.0)
		var dep := terrain.ridge_z(x) + terrain.slope_depth(x)
		var dr := absf(z - terrain.river_z(x))
		var n := terrain.n_mid.get_noise_2d(x * 0.7 + 500.0, z * 0.7)
		var r := rng.randf()
		if z < dep + 14.0 or dr < 12.0:
			continue
		var p := 0.10
		if dr < 34.0:
			p = 0.5
		elif n > 0.18:
			p = 0.6
		if r > p:
			continue
		var y := terrain.height(x, z)
		var s := rng.randf_range(0.8, 1.5)
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.9, 1.2), s))
		var xf := Transform3D(b, Vector3(x, y - 0.2, z))
		var c := Color(rng.randf(), rng.randf(), rng.randf(), rng.randf())
		if dr < 40.0 and rng.randf() < 0.5:
			tall.append(xf)
			customs2.append(c)
		else:
			broad.append(xf)
			customs.append(c)
	# 山脚的一排树
	var fx := -326.0
	while fx < 326.0:
		fx += rng.randf_range(5.0, 11.0)
		if rng.randf() < 0.6:
			var fz := terrain.ridge_z(fx) + terrain.slope_depth(fx) + rng.randf_range(8.0, 14.0)
			var fs := rng.randf_range(0.8, 1.35)
			var fb := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(fs, fs, fs))
			broad.append(Transform3D(fb, Vector3(fx, terrain.height(fx, fz) - 0.2, fz)))
			customs.append(Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	# 山脊背面
	for i in 520:
		var x := rng.randf_range(-325.0, 325.0)
		var d := -rng.randf_range(5.0, 66.0)
		if d > -42.0:
			continue
		var z := terrain.ridge_z(x) + d
		var s := rng.randf_range(0.7, 1.3)
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s))
		broad.append(Transform3D(b, Vector3(x, terrain.height(x, z) - 0.2, z)))
		customs.append(Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	# 麦田两端的树带
	for side: float in [-1.0, 1.0]:
		for i in 70:
			var x: float = side * (157.0 + rng.randf_range(0.0, 12.0))
			var z := terrain.ridge_z(x) + rng.randf_range(4.0, 106.0)
			var s := rng.randf_range(0.8, 1.4)
			var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s))
			broad.append(Transform3D(b, Vector3(x, terrain.height(x, z) - 0.2, z)))
			customs.append(Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/tree.gdshader")
	mat.set_shader_parameter("wind_tex", tex.wind)
	mat.set_shader_parameter("cloud_tex", tex.cloud)
	mat.set_shader_parameter("detail_tex", tex.detail)
	_add_tree_groups(_build_tree_mesh(11, 1.0, 1.0), mat, broad, customs)
	_add_tree_groups(_build_tree_mesh(12, 0.55, 1.9), mat, tall, customs2)

var tree_range := 900.0

func set_tree_range(v: float) -> void:
	tree_range = v
	for mi in get_children():
		if mi is MultiMeshInstance3D:
			(mi as MultiMeshInstance3D).visibility_range_end = v

func _add_tree_groups(mesh: ArrayMesh, mat: ShaderMaterial, xfs: Array[Transform3D], customs: Array[Color]) -> void:
	# 按 x 每 160 m 分组，便于视锥与距离裁剪
	var groups := {}
	for k in xfs.size():
		var gx := int(floor(xfs[k].origin.x / 160.0))
		if not groups.has(gx):
			groups[gx] = []
		groups[gx].append(k)
	for gx in groups:
		var ids: Array = groups[gx]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		# 必须开启实例色并设为白色：Compatibility 渲染器下只开自定义数据时顶点色会被清零
		mm.use_colors = true
		mm.mesh = mesh
		mm.instance_count = ids.size()
		for j in ids.size():
			var k: int = ids[j]
			mm.set_instance_transform(j, xfs[k])
			mm.set_instance_custom_data(j, customs[k])
			mm.set_instance_color(j, Color(1, 1, 1, 1))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = mat
		mi.visibility_range_end = tree_range
		mi.visibility_range_end_margin = 60.0
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)

## 低模树：树干 + 若干团树冠。COLOR: r 叶片(1)/树干(0)  g 明暗  b 冠内高度（遮蔽）
func _build_tree_mesh(seed_value: int, width: float, height_mul: float) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var v := PackedVector3Array()
	var nrm := PackedVector3Array()
	var col := PackedColorArray()
	var idx := PackedInt32Array()
	# 树干
	var sides := 5
	var th := 2.0 * height_mul
	for k in 2:
		var y := th * float(k)
		var r := 0.30 - 0.10 * float(k)
		for c in sides:
			var a := TAU * float(c) / float(sides)
			v.append(Vector3(cos(a) * r, y, sin(a) * r))
			nrm.append(Vector3(cos(a), 0.0, sin(a)))
			col.append(Color(0.0, 0.8, 0.0, 1.0))
	for c in sides:
		var p0 := c
		var p1 := (c + 1) % sides
		idx.append(p0)
		idx.append(p0 + sides)
		idx.append(p1)
		idx.append(p1)
		idx.append(p0 + sides)
		idx.append(p1 + sides)
	# 树冠：几团压扁的球
	var blobs := 8
	var segs := 8
	var rings := 5
	var cy := 3.9 * height_mul
	var crown := Vector3(0.0, cy + 0.3 * height_mul, 0.0)
	for b in blobs:
		var ang := rng.randf() * TAU
		var dist := 0.0 if b == 0 else rng.randf_range(1.0, 2.3) * width
		var off := Vector3(cos(ang) * dist, 0.0, sin(ang) * dist)
		if b > 0:
			off.y = (rng.randf_range(0.5, 1.6) if b < 5 else rng.randf_range(-1.0, 0.4)) * height_mul
		var rad := (2.3 if b == 0 else rng.randf_range(1.1, 1.7)) * width
		var base := v.size()
		var shade := rng.randf_range(0.75, 1.0)
		for j in rings + 1:
			var phi := PI * float(j) / float(rings)
			for c in segs:
				var th2 := TAU * float(c) / float(segs)
				var dirv := Vector3(sin(phi) * cos(th2), cos(phi) * 0.8, sin(phi) * sin(th2))
				var wob := 1.0 + rng.randf_range(-0.18, 0.18)
				var ppos := Vector3(0.0, cy, 0.0) + off + dirv * rad * wob
				v.append(ppos)
				# 法线：一半取自整棵树冠的中心，让树冠受光更整体、更圆润
				nrm.append((dirv.normalized() * 0.45 + (ppos - crown).normalized() * 0.55).normalized())
				col.append(Color(1.0, shade * rng.randf_range(0.85, 1.0) * (0.85 + 0.25 * dirv.y), clampf(0.5 + dirv.y * 0.5, 0.0, 1.0), 1.0))
		for j in rings:
			for c in segs:
				var p0 := base + j * segs + c
				var p1 := base + j * segs + (c + 1) % segs
				idx.append(p0)
				idx.append(p0 + segs)
				idx.append(p1)
				idx.append(p1)
				idx.append(p0 + segs)
				idx.append(p1 + segs)
	return _mesh(v, nrm, PackedVector2Array(), col, idx)

func _build_village() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 555
	var v := PackedVector3Array()
	var nrm := PackedVector3Array()
	var col := PackedColorArray()
	var idx := PackedInt32Array()
	# 单位房屋：墙体 1x1x1（底面在 y=0），双坡屋顶
	var w := 0.5
	var d := 0.5
	var rh := 0.5
	var wall := Color(0.86, 0.83, 0.76)
	var roof := Color(0.30, 0.22, 0.19)
	_box(v, nrm, col, idx, Vector3(-w, 0.0, -d), Vector3(w, 1.0, d), wall)
	# 屋顶两个坡面 + 山墙
	var a := Vector3(-w - 0.06, 1.0, -d - 0.06)
	var b := Vector3(w + 0.06, 1.0, -d - 0.06)
	var c := Vector3(w + 0.06, 1.0, d + 0.06)
	var e := Vector3(-w - 0.06, 1.0, d + 0.06)
	var r0 := Vector3(-w - 0.06, 1.0 + rh, 0.0)
	var r1 := Vector3(w + 0.06, 1.0 + rh, 0.0)
	_quad(v, nrm, col, idx, a, b, r1, r0, roof, Vector3(0.0, 0.6, -0.8))
	_quad(v, nrm, col, idx, c, e, r0, r1, roof, Vector3(0.0, 0.6, 0.8))
	_tri(v, nrm, col, idx, e, a, r0, wall, Vector3(-1.0, 0.0, 0.0))
	_tri(v, nrm, col, idx, b, c, r1, wall, Vector3(1.0, 0.0, 0.0))
	var mesh := _mesh(v, nrm, PackedVector2Array(), col, idx)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.9
	var xfs: Array[Transform3D] = []
	for i in 34:
		var x := rng.randf_range(-190.0, 30.0)
		var z := terrain.river_z(x) + rng.randf_range(48.0, 120.0)
		if absf(z - terrain.river_z(x)) < 30.0:
			continue
		var sx := rng.randf_range(7.0, 11.0)
		var sz := rng.randf_range(5.0, 6.5)
		var sy := rng.randf_range(3.2, 4.2)
		var basis := Basis(Vector3.UP, rng.randf_range(-0.35, 0.35)).scaled(Vector3(sx, sy, sz))
		xfs.append(Transform3D(basis, Vector3(x, terrain.height(x, z) - 0.2, z)))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xfs.size()
	for k in xfs.size():
		mm.set_instance_transform(k, xfs[k])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func _box(v: PackedVector3Array, nrm: PackedVector3Array, col: PackedColorArray, idx: PackedInt32Array, lo: Vector3, hi: Vector3, c: Color) -> void:
	var p := [
		Vector3(lo.x, lo.y, lo.z), Vector3(hi.x, lo.y, lo.z), Vector3(hi.x, hi.y, lo.z), Vector3(lo.x, hi.y, lo.z),
		Vector3(lo.x, lo.y, hi.z), Vector3(hi.x, lo.y, hi.z), Vector3(hi.x, hi.y, hi.z), Vector3(lo.x, hi.y, hi.z),
	]
	_quad(v, nrm, col, idx, p[0], p[1], p[2], p[3], c, Vector3(0, 0, -1))
	_quad(v, nrm, col, idx, p[5], p[4], p[7], p[6], c, Vector3(0, 0, 1))
	_quad(v, nrm, col, idx, p[4], p[0], p[3], p[7], c, Vector3(-1, 0, 0))
	_quad(v, nrm, col, idx, p[1], p[5], p[6], p[2], c, Vector3(1, 0, 0))
	_quad(v, nrm, col, idx, p[3], p[2], p[6], p[7], c, Vector3(0, 1, 0))

func _quad(v: PackedVector3Array, nrm: PackedVector3Array, col: PackedColorArray, idx: PackedInt32Array, a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color, n: Vector3) -> void:
	var base := v.size()
	for p in [a, b, c, d]:
		v.append(p)
		nrm.append(n)
		col.append(color)
	var nn := (b - a).cross(c - a)
	if nn.dot(n) > 0.0:
		idx.append_array([base, base + 2, base + 1, base, base + 3, base + 2])
	else:
		idx.append_array([base, base + 1, base + 2, base, base + 2, base + 3])

func _tri(v: PackedVector3Array, nrm: PackedVector3Array, col: PackedColorArray, idx: PackedInt32Array, a: Vector3, b: Vector3, c: Vector3, color: Color, n: Vector3) -> void:
	var base := v.size()
	for p in [a, b, c]:
		v.append(p)
		nrm.append(n)
		col.append(color)
	if (b - a).cross(c - a).dot(n) > 0.0:
		idx.append_array([base, base + 2, base + 1])
	else:
		idx.append_array([base, base + 1, base + 2])
