extends RefCounted
## 地形网格：主地形（1 m 网格）与外围远景（极坐标网格）。

const Terrain = preload("res://scripts/terrain.gd")

const MAIN_X0 := -330.0
const MAIN_X1 := 330.0
const MAIN_Z0 := -70.0
const MAIN_Z1 := 230.0

static func build_grid(t: Terrain, x0: float, x1: float, z0: float, z1: float, step: float) -> ArrayMesh:
	var nx := int(round((x1 - x0) / step)) + 1
	var nz := int(round((z1 - z0) / step)) + 1
	var hs := PackedFloat32Array()
	hs.resize(nx * nz)
	for j in nz:
		var z := z0 + float(j) * step
		for i in nx:
			hs[j * nx + i] = t.height(x0 + float(i) * step, z)
	var verts := PackedVector3Array()
	verts.resize(nx * nz)
	var norms := PackedVector3Array()
	norms.resize(nx * nz)
	var uvs := PackedVector2Array()
	uvs.resize(nx * nz)
	var cols := PackedColorArray()
	cols.resize(nx * nz)
	for j in nz:
		var z := z0 + float(j) * step
		for i in nx:
			var k := j * nx + i
			var x := x0 + float(i) * step
			var h := hs[k]
			verts[k] = Vector3(x, h, z)
			var hl := hs[k - 1] if i > 0 else h
			var hr := hs[k + 1] if i < nx - 1 else h
			var hd := hs[k - nx] if j > 0 else h
			var hu := hs[k + nx] if j < nz - 1 else h
			norms[k] = Vector3(hl - hr, 2.0 * step, hd - hu).normalized()
			uvs[k] = Vector2(z - t.ridge_z(x), x)
			cols[k] = Color(t.wheat_mask(x, z), t.path_mask(x, z), t.valley_mask(x, z), t.far_mask(x, z))
	var idx := PackedInt32Array()
	idx.resize((nx - 1) * (nz - 1) * 6)
	var w := 0
	for j in nz - 1:
		for i in nx - 1:
			var a := j * nx + i
			idx[w] = a
			idx[w + 1] = a + 1
			idx[w + 2] = a + nx
			idx[w + 3] = a + 1
			idx[w + 4] = a + nx + 1
			idx[w + 5] = a + nx
			w += 6
	return _mesh(verts, norms, uvs, cols, idx)

## 外围远景：以坡脚为圆心的极坐标网格，靠近主地形处略微下沉以免重叠
static func build_outer(t: Terrain) -> ArrayMesh:
	var segs := 480
	var radii: Array[float] = []
	var r := 120.0
	while r < 9500.0:
		radii.append(r)
		r *= 1.03 if r < 620.0 else 1.09
	var rows := radii.size()
	var verts := PackedVector3Array()
	verts.resize(rows * segs)
	var norms := PackedVector3Array()
	norms.resize(rows * segs)
	var uvs := PackedVector2Array()
	uvs.resize(rows * segs)
	var cols := PackedColorArray()
	cols.resize(rows * segs)
	for j in rows:
		var rr := radii[j]
		for i in segs:
			var a := TAU * float(i) / float(segs)
			var x := cos(a) * rr
			var z := sin(a) * rr + 60.0
			var h := t.height(x, z)
			if x > MAIN_X0 + 8.0 and x < MAIN_X1 - 8.0 and z > MAIN_Z0 + 8.0 and z < MAIN_Z1 - 8.0:
				h -= 1.2
			var k := j * segs + i
			verts[k] = Vector3(x, h, z)
			var e := 6.0
			norms[k] = Vector3(t.height(x - e, z) - t.height(x + e, z), 2.0 * e, t.height(x, z - e) - t.height(x, z + e)).normalized()
			uvs[k] = Vector2(z - t.ridge_z(x), x)
			cols[k] = Color(t.wheat_mask(x, z), t.path_mask(x, z), t.valley_mask(x, z), t.far_mask(x, z))
	var idx := PackedInt32Array()
	idx.resize((rows - 1) * segs * 6)
	var w := 0
	for j in rows - 1:
		for i in segs:
			var a := j * segs + i
			var b := j * segs + (i + 1) % segs
			var c := a + segs
			var d := b + segs
			idx[w] = a
			idx[w + 1] = c
			idx[w + 2] = b
			idx[w + 3] = b
			idx[w + 4] = c
			idx[w + 5] = d
			w += 6
	return _mesh(verts, norms, uvs, cols, idx)

static func _mesh(verts: PackedVector3Array, norms: PackedVector3Array, uvs: PackedVector2Array, cols: PackedColorArray, idx: PackedInt32Array) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
