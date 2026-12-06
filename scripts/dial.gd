extends Control
## 360° 风向旋钮：左键按住拖拽，指针指向任意方位角。
## 角度约定与场景一致：0° 为画面上方（-Z），顺时针增大，90° 为 +X。

signal angle_changed(deg: float)

const RADIUS := 30.0

var angle := 0.0
var _dragging := false

func _init() -> void:
	custom_minimum_size = Vector2(96, 96)
	mouse_filter = Control.MOUSE_FILTER_STOP

## 设置角度；silent=true 时不发信号（供界面同步回写，避免回环）
func set_angle(deg: float, silent: bool = false) -> void:
	angle = fposmod(deg, 360.0)
	queue_redraw()
	if not silent:
		angle_changed.emit(angle)

## 指向单位向量（xz 平面，与着色器的 g_wind_dir 同一约定）
func direction() -> Vector2:
	var r := deg_to_rad(angle)
	return Vector2(sin(r), -cos(r))

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var b := event as InputEventMouseButton
		if b.button_index == MOUSE_BUTTON_LEFT:
			_dragging = b.pressed
			if b.pressed:
				_aim(b.position)
				accept_event()
	elif event is InputEventMouseMotion and _dragging:
		_aim((event as InputEventMouseMotion).position)
		accept_event()

func _aim(pos: Vector2) -> void:
	var c := size * 0.5
	var v := pos - c
	if v.length() < 2.0:
		return
	set_angle(rad_to_deg(atan2(v.x, -v.y)))

func _draw() -> void:
	var c := size * 0.5
	var ft := ThemeDB.fallback_font
	draw_circle(c, RADIUS, Color(1, 1, 1, 0.05))
	draw_arc(c, RADIUS, 0.0, TAU, 72, Color(1, 1, 1, 0.38), 1.5)
	for i in 12:
		var a := TAU * float(i) / 12.0
		var d := Vector2(sin(a), -cos(a))
		var major := i % 3 == 0
		draw_line(c + d * (RADIUS - (6.0 if major else 3.0)), c + d * RADIUS, Color(1, 1, 1, 0.32 if major else 0.2), 1.0 if major else 0.8)
	for i in 4:
		var a2 := TAU * float(i) / 4.0
		var d2 := Vector2(sin(a2), -cos(a2))
		var s := str(int(rad_to_deg(a2)))
		var sz := ft.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 11)
		var p := c + d2 * (RADIUS + 11.0) - Vector2(sz.x * 0.5, sz.y * 0.32)
		draw_string(ft, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.85, 0.84, 0.80, 0.75))
	var wd := direction()
	draw_line(c, c + wd * (RADIUS - 5.0), Color(0.98, 0.82, 0.45), 2.5)
	draw_circle(c + wd * (RADIUS - 5.0), 3.5, Color(0.98, 0.82, 0.45))
	draw_circle(c, 2.5, Color(0.94, 0.93, 0.89, 0.9))
