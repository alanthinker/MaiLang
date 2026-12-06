extends Node3D
## 山脊上行走的小学生：程序化搭建的人偶（小黄帽、红领巾、书包）+ 程序化步态动画。

var phase := 0.0
var cycle_hz := 0.95
var _hips: Node3D
var _torso: Node3D
var _head: Node3D
var _thigh_l: Node3D
var _thigh_r: Node3D
var _shin_l: Node3D
var _shin_r: Node3D
var _arm_l: Node3D
var _arm_r: Node3D
var _fore_l: Node3D
var _fore_r: Node3D
var _scarf_tails: Array[Node3D] = []

func _ready() -> void:
	scale = Vector3(0.93, 0.93, 0.93)
	_build()

func _mat(c: Color, rough: float = 0.8) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m

func _capsule(parent: Node3D, r: float, h: float, pos: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = r
	cm.height = h
	cm.radial_segments = 10
	cm.rings = 4
	mi.mesh = cm
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)

func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)

func _sphere(parent: Node3D, r: float, pos: Vector3, mat: Material, sc: Vector3 = Vector3.ONE) -> void:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 14
	sm.rings = 8
	mi.mesh = sm
	mi.position = pos
	mi.scale = sc
	mi.material_override = mat
	parent.add_child(mi)

func _pivot(parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	return n

func _build() -> void:
	var skin := _mat(Color(0.90, 0.70, 0.56))
	var shirt := _mat(Color(0.95, 0.95, 0.93))
	var pants := _mat(Color(0.15, 0.24, 0.50))
	var shoe := _mat(Color(0.10, 0.10, 0.12))
	var cap := _mat(Color(0.98, 0.80, 0.10))
	var scarf := _mat(Color(0.86, 0.08, 0.08))
	var hair := _mat(Color(0.05, 0.045, 0.04))
	var bag := _mat(Color(0.18, 0.40, 0.68))
	var bag2 := _mat(Color(0.95, 0.80, 0.15))

	_hips = _pivot(self, Vector3(0.0, 0.66, 0.0))
	_box(_hips, Vector3(0.25, 0.15, 0.16), Vector3(0.0, 0.02, 0.0), pants)

	_torso = _pivot(_hips, Vector3.ZERO)
	_box(_torso, Vector3(0.29, 0.38, 0.17), Vector3(0.0, 0.27, 0.0), shirt)
	# 红领巾：领圈 + 结 + 两条飘带
	_sphere(_torso, 0.078, Vector3(0.0, 0.455, 0.0), scarf, Vector3(1.0, 0.42, 1.0))
	_sphere(_torso, 0.03, Vector3(0.0, 0.42, 0.092), scarf)
	for i in 2:
		var tail := _pivot(_torso, Vector3(-0.014 + 0.028 * float(i), 0.41, 0.096))
		_box(tail, Vector3(0.036, 0.15, 0.008), Vector3(0.0, -0.075, 0.0), scarf)
		_scarf_tails.append(tail)
	# 书包
	_box(_torso, Vector3(0.25, 0.30, 0.12), Vector3(0.0, 0.27, -0.14), bag)
	_box(_torso, Vector3(0.17, 0.12, 0.03), Vector3(0.0, 0.20, -0.205), bag2)
	for sx: float in [-1.0, 1.0]:
		_box(_torso, Vector3(0.035, 0.34, 0.012), Vector3(0.085 * sx, 0.30, 0.088), bag)

	# 头：脖子、脸、头发、小黄帽
	_head = _pivot(_torso, Vector3(0.0, 0.47, 0.0))
	_capsule(_head, 0.035, 0.08, Vector3(0.0, 0.03, 0.0), skin)
	_sphere(_head, 0.105, Vector3(0.0, 0.155, 0.006), skin)
	_sphere(_head, 0.11, Vector3(0.0, 0.172, -0.02), hair, Vector3(1.0, 0.95, 1.0))
	_sphere(_head, 0.115, Vector3(0.0, 0.215, 0.0), cap, Vector3(1.0, 0.55, 1.0))
	_sphere(_head, 0.09, Vector3(0.0, 0.2, 0.11), cap, Vector3(1.0, 0.12, 0.75))

	# 手臂
	for sx: float in [-1.0, 1.0]:
		var arm := _pivot(_torso, Vector3(0.17 * sx, 0.40, 0.0))
		_capsule(arm, 0.036, 0.22, Vector3(0.0, -0.09, 0.0), shirt)
		var fore := _pivot(arm, Vector3(0.0, -0.19, 0.0))
		_capsule(fore, 0.028, 0.20, Vector3(0.0, -0.09, 0.0), skin)
		_sphere(fore, 0.036, Vector3(0.0, -0.20, 0.0), skin)
		if sx < 0.0:
			_arm_l = arm
			_fore_l = fore
		else:
			_arm_r = arm
			_fore_r = fore

	# 腿
	for sx: float in [-1.0, 1.0]:
		var thigh := _pivot(_hips, Vector3(0.075 * sx, -0.02, 0.0))
		_capsule(thigh, 0.055, 0.34, Vector3(0.0, -0.15, 0.0), pants)
		var shin := _pivot(thigh, Vector3(0.0, -0.30, 0.0))
		_capsule(shin, 0.045, 0.33, Vector3(0.0, -0.145, 0.0), pants)
		_box(shin, Vector3(0.085, 0.07, 0.20), Vector3(0.0, -0.315, 0.045), shoe)
		if sx < 0.0:
			_thigh_l = thigh
			_shin_l = shin
		else:
			_thigh_r = thigh
			_shin_r = shin

func animate(delta: float, speed_factor: float, gust: float) -> void:
	phase += delta * TAU * cycle_hz * speed_factor
	var s := sin(phase)
	var c := cos(phase)
	var amp := 0.50
	_thigh_l.rotation.x = -amp * s
	_thigh_r.rotation.x = amp * s
	_shin_l.rotation.x = 0.9 * pow(maxf(c, 0.0), 1.3)
	_shin_r.rotation.x = 0.9 * pow(maxf(-c, 0.0), 1.3)
	_arm_l.rotation.x = 0.42 * s
	_arm_r.rotation.x = -0.42 * s
	_fore_l.rotation.x = -0.25 - 0.2 * maxf(-s, 0.0)
	_fore_r.rotation.x = -0.25 - 0.2 * maxf(s, 0.0)
	_hips.position.y = 0.66 + 0.016 * cos(2.0 * phase)
	_torso.rotation = Vector3(0.07, 0.07 * s, 0.02 * s)
	_head.rotation = Vector3(-0.04, -0.06 * s, 0.0)
	var tm := float(Time.get_ticks_msec()) * 0.001
	for i in _scarf_tails.size():
		var tail := _scarf_tails[i]
		tail.rotation.x = -0.22 - 0.5 * gust + 0.10 * sin(phase * 2.0 + float(i)) + 0.3 * gust * sin(tm * 11.0 + float(i) * 2.0)
		tail.rotation.z = 0.16 * (float(i) * 2.0 - 1.0) + 0.14 * gust * sin(tm * 8.0 + float(i))
