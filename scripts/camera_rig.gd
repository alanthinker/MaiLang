extends Node3D
## 镜头：山脊漫步(第一人称) / 跟随 / 麦田低机位 / 全景 / 自由视角 / 自动巡演。
## 镜头切换用黑场过渡；人物始终沿山脊小路行走。
## 自动巡航开启时镜头沿山脊持续推进；关闭时停在当前机位，由鼠标 + WASD/方向键操控（类 CS）。

const Terrain = preload("res://scripts/terrain.gd")

signal mode_changed(mode: String)

const TOUR := ["walk", "follow", "low", "wide"]
const TOUR_TIMES := [16.0, 14.0, 12.0, 12.0]
const LOOK_SENS := 0.002    # 鼠标转向灵敏度（弧度/屏幕像素）
const MIN_EYE := 0.4        # 手动机位离地高度下限

var terrain: Terrain
var cam: Camera3D
var mode := "low"
var t := 0.0
var walk_x := -95.0
var walk_dir := 1.0
var walk_speed := 1.15
var cruise := false      # 自动巡航：镜头沿山脊持续向前推进；关闭时停在当前机位，由鼠标 + WASD/方向键操控
var yaw_cur := 0.0
var head_height := 1.25
var tour_enabled := false
var _tour_t := 0.0
var _tour_index := 0
var _fade := 0.0
var _fade_target := 0.0
var _pending_mode := ""
var _fade_rect: ColorRect
var _free_pos := Vector3.ZERO
var _free_yaw := 0.0
var _free_pitch := 0.0
var _free_init := false
var _man_init := false
var _man_pos := Vector3.ZERO
var _man_yaw := 0.0
var _man_pitch := 0.0
var _man_eye := 1.55
var _captured := false

func _ready() -> void:
	cam = Camera3D.new()
	cam.fov = 60.0
	cam.near = 0.08
	cam.far = 14000.0
	add_child(cam)
	cam.current = true
	yaw_cur = _walk_yaw()
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	_fade_rect = ColorRect.new()
	_fade_rect.color = Color(0.0, 0.0, 0.0, 0.0)
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_fade_rect)

## 行走者（镜头）在山脊小路上的落脚点
func walker_pos() -> Vector3:
	var z := terrain.ridge_z(walk_x) + 0.1
	return Vector3(walk_x, terrain.height(walk_x, z), z)

## 漫步镜头的目标朝向：垂直于山脊线朝下坡，再向行进方向偏一点
func _walk_yaw() -> float:
	var k := (terrain.ridge_z(walk_x + 1.0) - terrain.ridge_z(walk_x - 1.0)) * 0.5
	return -atan(k) + deg_to_rad(6.0) * walk_dir + sin(t * 0.19) * 0.08

## 行走方向（单位向量，xz 平面）
func walker_fwd() -> Vector3:
	var dz := (terrain.ridge_z(walk_x + 0.5) - terrain.ridge_z(walk_x - 0.5))
	return Vector3(walk_dir, 0.0, dz * walk_dir).normalized()

func set_fade(a: float, instant: bool = false) -> void:
	_fade_target = a
	if instant:
		_fade = a
		_fade_rect.color.a = a

func set_mode(m: String, instant: bool = false, keep_tour: bool = false) -> void:
	if not keep_tour:
		tour_enabled = false
	if m == mode and _pending_mode == "":
		mode_changed.emit(mode)
		return
	if instant:
		_apply_mode(m)
		return
	_pending_mode = m
	_fade_target = 1.0

## 自动巡航开关：开启时镜头沿山脊持续推进；关闭时从当前机位转为手动操控
func set_cruise(on: bool) -> void:
	cruise = on
	_man_init = false
	if on:
		_set_captured(false)

## 释放鼠标（Esc）。返回此前是否处于锁定状态。
func release_mouse() -> bool:
	if not _captured:
		return false
	_set_captured(false)
	return true

func _set_captured(on: bool) -> void:
	_captured = on
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if on else Input.MOUSE_MODE_VISIBLE

func start_tour() -> void:
	tour_enabled = true
	_tour_t = 0.0
	_tour_index = TOUR.find(mode)
	if _tour_index < 0:
		_tour_index = 0
	set_mode(TOUR[_tour_index], false, true)

func _apply_mode(m: String) -> void:
	mode = m
	_pending_mode = ""
	_man_init = false
	if m == "free" and not _free_init:
		_free_init = true
		_free_pos = cam.global_position
		var fwd := -cam.global_basis.z
		_free_yaw = atan2(fwd.x, fwd.z)
		_free_pitch = asin(clampf(fwd.y, -1.0, 1.0))
	mode_changed.emit(mode)

func _unhandled_input(event: InputEvent) -> void:
	if mode == "free":
		if event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
			var mm := event as InputEventMouseMotion
			_free_yaw -= mm.relative.x * 0.003
			_free_pitch = clampf(_free_pitch - mm.relative.y * 0.003, -1.5, 1.5)
		return
	if cruise:
		return
	if event is InputEventMouseButton and event.pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		# 点击画面锁定鼠标进入视角操控（类 CS），Esc 释放
		_set_captured(true)
	elif event is InputEventMouseMotion and _captured:
		var mm := event as InputEventMouseMotion
		# 用未缩放的屏幕位移，灵敏度不随窗口尺寸变化
		var rel := mm.screen_relative if mm.screen_relative != Vector2.ZERO else mm.relative
		_man_yaw -= rel.x * LOOK_SENS
		_man_pitch = clampf(_man_pitch - rel.y * LOOK_SENS, -1.5, 1.5)

func _process(delta: float) -> void:
	if cruise:
		t += delta
	# 黑场过渡
	if _fade != _fade_target:
		var sp := 3.2 if _fade_target > _fade else 1.1
		_fade = move_toward(_fade, _fade_target, delta * sp)
		_fade_rect.color.a = _fade
		if _fade >= 1.0 and _pending_mode != "":
			_apply_mode(_pending_mode)
			_fade_target = 0.0
	# 巡演
	if tour_enabled and _pending_mode == "":
		_tour_t += delta
		if _tour_t > float(TOUR_TIMES[_tour_index]):
			_tour_t = 0.0
			_tour_index = (_tour_index + 1) % TOUR.size()
			set_mode(TOUR[_tour_index], false, true)
	# 行走（自动巡航关闭时停在原地；t 不再推进，各机位的缓慢漂移也随之冻结）
	if cruise:
		walk_x += walk_dir * walk_speed * delta
		if walk_x > 108.0:
			walk_dir = -1.0
		elif walk_x < -108.0:
			walk_dir = 1.0
	# 自动巡航或自由视角下释放鼠标，以便点选界面
	if (cruise or mode == "free") and _captured:
		_set_captured(false)
	cam.global_transform = _shot(mode) if (cruise or mode == "free") else _manual()

func _shot(m: String) -> Transform3D:
	var p := walker_pos()
	var wd := walk_dir
	match m:
		"walk":
			var bob := sin(t * TAU * 1.7) * 0.018
			var sway := cos(t * TAU * 0.85) * 0.012
			yaw_cur = lerp_angle(yaw_cur, _walk_yaw(), 1.0 - exp(-get_process_delta_time() * 0.9))
			var pitch := deg_to_rad(-23.0) + sin(t * 0.23 + 1.0) * 0.03
			var fwd := Vector3(sin(yaw_cur), 0.0, cos(yaw_cur))
			var right := Vector3(fwd.z, 0.0, -fwd.x)
			var eye := p + Vector3(0.0, head_height + bob, 0.0) + right * sway
			return Transform3D(Basis.looking_at(fwd * cos(pitch) + Vector3.UP * sin(pitch), Vector3.UP), eye)
		"follow":
			var eye := p + Vector3(-3.3 * wd + 0.4 * sin(t * 0.13), 2.15 + 0.15 * sin(t * 0.09), -2.7)
			var look := p + Vector3(5.0 * wd, 0.4, 9.0)
			return Transform3D(Basis.looking_at((look - eye).normalized(), Vector3.UP), eye)
		"low":
			# 麦田里的低机位：站在坡腰的麦穗之上，顺着山脊斜向下看麦浪
			var cx := walk_x + 6.0 * wd + 2.0 * sin(t * 0.07)
			var cz := terrain.ridge_z(cx) + 22.0 + 2.5 * sin(t * 0.05 + 1.0)
			var eye := Vector3(cx, terrain.height(cx, cz) + 1.55, cz)
			var fwd := Vector3(wd * 0.80, -0.205, 0.56).normalized()
			return Transform3D(Basis.looking_at(fwd, Vector3.UP), eye)
		"wide":
			var cx := 55.0 * sin(t * 0.045 + 0.6)
			var eye := Vector3(cx, terrain.ridge_h(cx) + 13.0, terrain.ridge_z(cx) - 8.0)
			var look := Vector3(cx + 10.0, terrain.ridge_h(cx) - 16.0, terrain.ridge_z(cx) + 50.0)
			return Transform3D(Basis.looking_at((look - eye).normalized(), Vector3.UP), eye)
		"top":
			var eye := Vector3(0.0, 150.0, 52.0)
			return Transform3D(Basis.looking_at(Vector3(0.0, -1.0, 0.0001).normalized(), Vector3(0.0, 0.0, 1.0)), eye)
		"free":
			var mv := Vector3.ZERO
			if Input.is_key_pressed(KEY_W):
				mv.z -= 1.0
			if Input.is_key_pressed(KEY_S):
				mv.z += 1.0
			if Input.is_key_pressed(KEY_A):
				mv.x -= 1.0
			if Input.is_key_pressed(KEY_D):
				mv.x += 1.0
			if Input.is_key_pressed(KEY_E):
				mv.y += 1.0
			if Input.is_key_pressed(KEY_Q):
				mv.y -= 1.0
			var sp := 30.0 if Input.is_key_pressed(KEY_SHIFT) else 6.0
			var fwd := Vector3(sin(_free_yaw) * cos(_free_pitch), sin(_free_pitch), cos(_free_yaw) * cos(_free_pitch))
			var basis := Basis.looking_at(fwd, Vector3.UP)
			_free_pos += basis * mv * sp * get_process_delta_time()
			return Transform3D(basis, _free_pos)
	return Transform3D(Basis.IDENTITY, p + Vector3(0.0, 1.25, 0.0))

## 自动巡航关闭时的手动机位：从当前机位出发，鼠标转向，WASD/方向键水平移动并贴地行走，E/Q 升降离地高度
func _manual() -> Transform3D:
	if not _man_init:
		_man_init = true
		var base := _shot(mode)
		_man_pos = base.origin
		var fwd := -base.basis.z
		_man_yaw = atan2(fwd.x, fwd.z)
		_man_pitch = asin(clampf(fwd.y, -1.0, 1.0))
		_man_eye = maxf(_man_pos.y - terrain.height(_man_pos.x, _man_pos.z), MIN_EYE)
	var mv := Vector3.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		mv.z -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		mv.z += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		mv.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		mv.x += 1.0
	if Input.is_key_pressed(KEY_E):
		mv.y += 1.0
	if Input.is_key_pressed(KEY_Q):
		mv.y -= 1.0
	var sp := 30.0 if Input.is_key_pressed(KEY_SHIFT) else 6.0
	var dt := get_process_delta_time()
	var hf := Vector3(sin(_man_yaw), 0.0, cos(_man_yaw))
	var right := Vector3(-hf.z, 0.0, hf.x)
	_man_pos += (hf * -mv.z + right * mv.x) * sp * dt
	_man_eye = maxf(_man_eye + mv.y * sp * dt, MIN_EYE)
	_man_pos.y = terrain.height(_man_pos.x, _man_pos.z) + _man_eye
	var look := Vector3(sin(_man_yaw) * cos(_man_pitch), sin(_man_pitch), cos(_man_yaw) * cos(_man_pitch))
	return Transform3D(Basis.looking_at(look, Vector3.UP), _man_pos)
