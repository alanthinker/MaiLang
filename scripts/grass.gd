extends Node3D
## 山脊小路两旁的野草（MultiMesh，按 12 m 分块并带可见距离）。

const Terrain = preload("res://scripts/terrain.gd")

const CHUNK := 12.0

var terrain: Terrain
var mesh: ArrayMesh
var mat: ShaderMaterial
var vis_end := 42.0
var _nodes: Array[MultiMeshInstance3D] = []

func setup(t: Terrain, tex: Dictionary) -> void:
	terrain = t
	mesh = build_tuft_mesh(77, 14, 0.10)
	mat = ShaderMaterial.new()
	mat.shader = load("res://shaders/grass.gdshader")
	mat.set_shader_parameter("wind_tex", tex.wind)
	mat.set_shader_parameter("cloud_tex", tex.cloud)
	mat.set_shader_parameter("detail_tex", tex.detail)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var cx := int(floor(-330.0 / CHUNK))
	var cx1 := int(ceil(330.0 / CHUNK))
	for c in range(cx, cx1):
		var x0 := float(c) * CHUNK
		var xforms: Array[Transform3D] = []
		var customs: Array[Color] = []
		var hmin := 1e9
		var hmax := -1e9
		var n := int(CHUNK * 3.3 * 30.0)
		for k in n:
			var px := x0 + rng.randf() * CHUNK
			var rz := terrain.ridge_z(px)
			var d: float
			if rng.randf() < 0.36:
				d = rng.randf_range(0.85, 1.7)      # 小路与麦田之间
			else:
				d = -rng.randf_range(0.85, 3.4)     # 小路背面
			var pz := rz + d
			var y := terrain.height(px, pz)
			hmin = minf(hmin, y)
			hmax = maxf(hmax, y)
			var s := rng.randf_range(0.75, 1.35)
			var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.8, 1.25), s))
			xforms.append(Transform3D(b, Vector3(px, y - 0.02, pz)))
			customs.append(Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = mesh
		mm.instance_count = xforms.size()
		for k in xforms.size():
			mm.set_instance_transform(k, xforms[k])
			mm.set_instance_custom_data(k, customs[k])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = mat
		mi.custom_aabb = AABB(Vector3(x0, hmin - 0.3, terrain.ridge_z(x0 + CHUNK * 0.5) - 3.6), Vector3(CHUNK, hmax - hmin + 1.2, 6.2))
		mi.visibility_range_end = vis_end
		mi.visibility_range_end_margin = 4.0
		mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_nodes.append(mi)

func set_visible_range(v: float) -> void:
	vis_end = v
	for mi in _nodes:
		mi.visibility_range_end = v

static func build_tuft_mesh(seed_value: int, blades: int, radius: float) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var v := PackedVector3Array()
	var nrm := PackedVector3Array()
	var uv := PackedVector2Array()
	var col := PackedColorArray()
	var idx := PackedInt32Array()
	var segs := 3
	for b in blades:
		var rr := sqrt(rng.randf()) * radius
		var aa := rng.randf() * TAU
		var base := Vector3(cos(aa) * rr, 0.0, sin(aa) * rr)
		var az := rng.randf() * TAU
		var dirh := Vector3(cos(az), 0.0, sin(az))
		var side := Vector3(-dirh.z, 0.0, dirh.x)
		var hgt := rng.randf_range(0.10, 0.34)
		var lean := rng.randf_range(0.12, 0.65)
		var wd := rng.randf_range(0.0035, 0.0065)
		var rnd := rng.randf()
		var b0 := v.size()
		for k in segs:
			var t := float(k) / float(segs)
			var c := base + dirh * (hgt * lean * t * t) + Vector3.UP * (hgt * t * (1.0 - 0.15 * t))
			var w := wd * (1.0 - 0.65 * t)
			v.append(c - side * w)
			v.append(c + side * w)
			for q in 2:
				nrm.append(Vector3(dirh.x * 0.4, 1.0, dirh.z * 0.4).normalized())
				uv.append(Vector2(t, rnd))
				col.append(Color(0.0, t, 0.0, 1.0))
		v.append(base + dirh * (hgt * lean) + Vector3.UP * (hgt * 0.85))
		nrm.append(Vector3.UP)
		uv.append(Vector2(1.0, rnd))
		col.append(Color(0.0, 1.0, 0.0, 1.0))
		for k in segs - 1:
			var p0 := b0 + k * 2
			idx.append(p0)
			idx.append(p0 + 1)
			idx.append(p0 + 2)
			idx.append(p0 + 1)
			idx.append(p0 + 3)
			idx.append(p0 + 2)
		var p0 := b0 + (segs - 1) * 2
		idx.append(p0)
		idx.append(p0 + 1)
		idx.append(p0 + 2)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = nrm
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_COLOR] = col
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
