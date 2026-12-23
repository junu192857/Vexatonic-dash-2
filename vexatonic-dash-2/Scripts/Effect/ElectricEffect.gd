class_name ElectricEffect
extends Control

@export var electric_color := Color("ff23ffff")
@export_range(1.0, 20.0, 0.5, "suffix:px") var line_width := 7.0
@export_range(1.0, 96.0, 1.0, "suffix:px") var glow_width := 32.0
@export_range(0.0, 2.0, 0.05) var glow_strength := 3.0
@export_range(0.1, 5.0, 0.1, "suffix:s") var duration := 1.0
@export_range(0.0, 200.0, 1.0, "suffix:px") var amplitude := 80.0
## 전류가 지나간 뒤에도 남는 선의 불투명도
@export_range(0.0, 1.0, 0.01) var trail_alpha := 0.32
## 밝은 선두에서 잔상까지의 거리
@export_range(10.0, 500.0, 1.0, "suffix:px") var pulse_length := 200.0

# 각 글자 영역의 가로 비율과 기준선에서의 높이. 양 끝은 수평으로 이어진다.
const FULL_WAVE := [
	Vector2(0.10, 0), Vector2(0.17, -1), Vector2(0.24, 0.86),
	Vector2(0.33, -0.48), Vector2(0.38, 0.44), Vector2(0.43, 0),
	Vector2(0.65, 0), Vector2(0.69, 0.44), Vector2(0.77, -0.86),
	Vector2(0.83, 1), Vector2(0.89, 0),
]
const VEXATONIC_WAVE := [
	Vector2(0.035, 0), Vector2(0.075, -0.8), Vector2(0.095, 0.78),
	Vector2(0.145, -1), Vector2(0.17, 0.52), Vector2(0.19, 0),
	Vector2(0.27, 0), Vector2(0.30, -0.55), Vector2(0.325, 0.61),
	Vector2(0.35, -0.15), Vector2(0.365, 0), Vector2(0.46, 0),
	Vector2(0.49, 0.82), Vector2(0.55, -1), Vector2(0.58, 0),
	Vector2(0.71, 0), Vector2(0.74, 0.52), Vector2(0.77, -0.75),
	Vector2(0.80, 1), Vector2(0.84, 0),
]

var _path := PackedVector2Array()
var _distances := PackedFloat32Array()
var _lines: Array[Line2D] = []
var _brightness := Gradient.new()
var _tween: Tween


func _ready() -> void:
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for layer in ["OuterGlow", "InnerGlow", "Body", "Core"]:
		var line := Line2D.new()
		line.name = layer
		line.gradient = _brightness
		line.antialiased = true
		line.end_cap_mode = Line2D.LINE_CAP_ROUND
		if layer.ends_with("Glow"):
			line.material = additive
			line.joint_mode = Line2D.LINE_JOINT_ROUND
		add_child(line)
		_lines.append(line)


func play(full: Label, slash: Control, vexatonic: Label) -> void:
	_build_path(full, slash, vexatonic)
	_play_path(electric_color)


func play_straight(label: Label) -> void:
	var y := (get_global_transform().affine_inverse() * label.get_global_rect().get_center()).y
	_path = PackedVector2Array([Vector2(0.0, y), Vector2(size.x, y)])
	_play_path(label.get_theme_color("font_color"))


func _play_path(tint: Color) -> void:
	stop()
	_distances.resize(_path.size())
	_distances[0] = 0.0
	for i in range(1, _path.size()):
		_distances[i] = _distances[i - 1] + _path[i - 1].distance_to(_path[i])

	_style_lines(tint)
	show()
	_tween = create_tween()
	_tween.tween_method(_reveal, 0.0, _distances[-1], duration)
	# 오른쪽 끝에 도달하면 선두의 빛도 잔상 밝기로 돌아간다.
	_tween.tween_method(_fade_tip, 1.0, trail_alpha, 0.12)


func stop() -> void:
	if _tween:
		_tween.kill()
		_tween = null
	hide()
	for line in _lines:
		line.clear_points()


func _style_lines(tint: Color) -> void:
	var dim := Color(Color.WHITE, trail_alpha)
	_brightness.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	_brightness.colors = PackedColorArray([dim, dim, Color.WHITE])
	var widths := [glow_width, glow_width * 0.5, line_width, line_width * 0.43]
	var colors := [
		Color(tint, 0.12 * glow_strength), Color(tint, 0.35 * glow_strength),
		tint, tint.lerp(Color.WHITE, 0.72),
	]
	for i in _lines.size():
		_lines[i].width = widths[i]
		_lines[i].self_modulate = colors[i]


func _build_path(full: Label, slash: Control, vexatonic: Label) -> void:
	# 글자와 회전한 사선을 이 Control의 로컬 좌표로 변환한다.
	var local := get_global_transform().affine_inverse()
	var upper := local * full.get_global_rect()
	var lower := local * vexatonic.get_global_rect()
	var beam := local * slash.get_global_transform()
	var edge := beam * Vector2(slash.size.x + line_width, 0.0)
	var slope := beam.y.x / beam.y.y
	var y1 := upper.get_center().y
	var y2 := lower.get_center().y
	var entry := Vector2(edge.x + (y1 - edge.y) * slope, y1)
	var exit_point := Vector2(edge.x + (y2 - edge.y) * slope, y2)

	_path = PackedVector2Array([Vector2(0.0, y1)])
	_append_wave(FULL_WAVE, upper.position.x, minf(upper.end.x, entry.x), y1)
	_path.append(entry)
	_path.append(exit_point)
	_append_wave(VEXATONIC_WAVE, maxf(lower.position.x, exit_point.x), lower.end.x, y2)
	# 마지막 글자 바깥의 작은 박동
	_append_wave([Vector2(0.1, 0), Vector2(0.28, -0.45), Vector2(0.39, 0.6),
		Vector2(0.5, 0)], lower.end.x, size.x, y2)
	_path.append(Vector2(size.x, y2))


func _append_wave(wave: Array, left: float, right: float, baseline: float) -> void:
	if right <= left:
		return
	for point: Vector2 in wave:
		_path.append(Vector2(lerpf(left, right, point.x), baseline + point.y * amplitude))


func _point_at(distance: float, next: int) -> Vector2:
	var fraction := inverse_lerp(_distances[next - 1], _distances[next], distance)
	return _path[next - 1].lerp(_path[next], fraction)


func _reveal(distance: float) -> void:
	if distance <= 0.0:
		return
	# 긴 직선에서도 밝은 구간이 일정하도록 꼬리와 선두의 경계점을 보간한다.
	var head := _distances.bsearch(distance)
	var tail := maxf(0.0, distance - pulse_length)
	var points := _path.slice(0, head)
	var split := _distances.bsearch(tail)
	if split > 0 and not is_equal_approx(_distances[split], tail):
		points.insert(split, _point_at(tail, split))
	points.append(_point_at(distance, head))
	_brightness.set_offset(1, maxf(0.0001, tail / distance))
	for line in _lines:
		line.points = points


func _fade_tip(alpha: float) -> void:
	_brightness.set_color(2, Color(Color.WHITE, alpha))
