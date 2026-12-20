@tool
extends Control
class_name PolygonControl

## Control의 사각 영역을 기준으로 크기가 조절되는 다각형.
## 2D 편집기에서 '꼭짓점 편집'을 켜면 외곽선을 직접 수정할 수 있다.

## 왼쪽 위가 (0, 0), 오른쪽 아래가 (1, 1). 첫 점은 끝에 다시 넣지 않는다.
@export var points := PackedVector2Array([
	Vector2(0, 0), Vector2(1, 0), Vector2(1, 0.7), Vector2(0.85, 1), Vector2(0, 1)
]):
	set(value):
		points = value
		_valid = is_valid_polygon(points)
		queue_redraw()
		if Engine.is_editor_hint():
			update_configuration_warnings()

@export var color := Color.WHITE:
	set(value):
		color = value
		queue_redraw()

## GradientTexture2D를 지정하면 영역 전체에 그라데이션이 적용된다.
@export var texture: Texture2D:
	set(value):
		texture = value
		queue_redraw()

@export_group("Border")
@export_range(0, 64, 0.5, "or_greater", "suffix:px") var border_width := 0.0:
	set(value):
		border_width = value
		queue_redraw()

@export var border_color := Color.WHITE:
	set(value):
		border_color = value
		queue_redraw()

## 테두리 안팎으로 번지는 네온 효과의 폭. 0이면 비활성화된다.
@export_range(0, 32, 0.5, "or_greater", "suffix:px") var glow_width := 0.0:
	set(value):
		glow_width = value
		queue_redraw()

var _valid := true


static func is_valid_polygon(vertices: PackedVector2Array) -> bool:
	var count := vertices.size()
	if count < 3:
		return false
	var twice_area := 0.0
	for i in count:
		var p := vertices[i]
		if not p.is_finite() or p != p.clamp(Vector2.ZERO, Vector2.ONE) or vertices.find(p) != i:
			return false
		var q := vertices[(i + 1) % count]
		twice_area += p.cross(q)
		# 이웃한 변은 원래 꼭짓점을 공유하므로 교차 검사에서 제외한다.
		for j in range(i + 2, count):
			if i == 0 and j == count - 1:
				continue
			var end := vertices[(j + 1) % count]
			if Geometry2D.segment_intersects_segment(p, q, vertices[j], end) != null:
				return false
	return not is_zero_approx(twice_area) and not Geometry2D.triangulate_polygon(vertices).is_empty()


func _get_configuration_warnings() -> PackedStringArray:
	if not _valid:
		return ["0~1 범위에서 서로 다른 꼭짓점 3개 이상으로 교차하지 않는 다각형을 만들어 주세요."]
	return []


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()


func _has_point(point: Vector2) -> bool:
	return _valid and size.x > 0 and size.y > 0 and Geometry2D.is_point_in_polygon(point / size, points)


func _draw() -> void:
	if not _valid or size.x <= 0 or size.y <= 0:
		return
	var vertices := PackedVector2Array()
	for point in points:
		vertices.append(point * size)
	draw_colored_polygon(vertices, color, points, texture)

	if border_width <= 0:
		return
	vertices.append(vertices[0])
	if glow_width > 0:
		for step in range(6, 0, -1):
			var glow := Color(border_color, border_color.a * (7 - step) * 0.025)
			draw_polyline(vertices, glow, border_width + 2.0 * glow_width * step / 6.0, true)
	draw_polyline(vertices, border_color, border_width, true)
