extends Connector
class_name SuregiConnector

var line:Line2D
# data.color는 직전 노트, next_color는 직후 노트의 색상 번호이다. -1은 노트 없음.
var next_color: int = -1

const BLEND_START = 0.45
const BLEND_END = 0.55
static var _blend_gradients: Dictionary = {}

func set_connector_data(p_color:int, start_time, end_time, p_lane: Lane, first: bool) -> float:
	line = $Line2D
	lane = p_lane
	var start_height
	if p_lane != null:
		start_height = PlayerManager.gameplay.mirror_y(p_lane.get_height(PositionCalculator.get_time_from_posx(PositionCalculator.get_posx_from_time(start_time) - GameConstants.NOTE_WIDTH))) if first else \
					   PlayerManager.gameplay.mirror_y(p_lane.get_height(start_time))

	line.add_point(Vector2.ZERO)
# 다음 keyframe이 나오기 전까지만 찍도록 end_time 조정
	for kf in p_lane.keyframes:
		if (kf.kf.x > start_time):
			if kf.kf.x >= end_time:
				line.add_point(Vector2(PositionCalculator.get_posx_from_time(end_time) - PositionCalculator.get_posx_from_time(start_time), PlayerManager.gameplay.mirror_y(p_lane.get_height(end_time)) - start_height))
				break
			else:
				line.add_point(Vector2(PositionCalculator.get_posx_from_time(kf.kf.x) - PositionCalculator.get_posx_from_time(start_time), PlayerManager.gameplay.mirror_y(kf.kf.y) - start_height))


	data = ConnectorData.new(p_color, PositionCalculator.get_posx_from_time(end_time) - PositionCalculator.get_posx_from_time(start_time), PlayerManager.gameplay.mirror_y(p_lane.get_height(end_time)) - start_height)
	set_color()
	return end_time

func set_color():
	line.gradient = null
	line.modulate = Color.WHITE
	visible = PlayerManager.display.suregi_connector_display != GameEnums.SUREGI_CONNECTOR_DISPLAY.Off

	match PlayerManager.display.suregi_connector_display:
		GameEnums.SUREGI_CONNECTOR_DISPLAY.Previous:
			line.modulate = _note_color(data.color)
		GameEnums.SUREGI_CONNECTOR_DISPLAY.Next:
			line.modulate = _note_color(next_color)
		GameEnums.SUREGI_CONNECTOR_DISPLAY.Blend:
			if data.color == -1:
				line.modulate = _note_color(next_color)
			elif next_color == -1 or data.color == next_color:
				line.modulate = _note_color(data.color)
			else:
				# 전체 연결선의 실제 길이를 기준으로 45~55% 구간에서만 전환.
				_insert_blend_points()
				line.gradient = _get_blend_gradient(data.color, next_color)


static func _note_color(color_index: int) -> Color:
	return Color.WHITE if color_index == -1 else GameColors.UNPROCESSED_COLORS[color_index]


static func _get_blend_gradient(previous: int, next: int) -> Gradient:
	# 같은 색상 조합은 하나의 Gradient 리소스를 공유한다.
	var key := Vector2i(previous, next)
	if not _blend_gradients.has(key):
		var gradient := Gradient.new()
		var from_color := _note_color(previous)
		var to_color := _note_color(next)
		gradient.offsets = PackedFloat32Array([0.0, BLEND_START, BLEND_END, 1.0])
		gradient.colors = PackedColorArray([from_color, from_color, to_color, to_color])
		_blend_gradients[key] = gradient
	return _blend_gradients[key]


func _insert_blend_points() -> void:
	# 직선처럼 중간 점이 없는 경우에도 그라데이션 경계를 정확하게 그리도록
	# 45%, 55% 지점에 기존 선 위의 점을 추가한다.
	var original := line.points
	if original.size() < 2:
		return
	var total_length := 0.0
	for i in range(1, original.size()):
		total_length += original[i - 1].distance_to(original[i])
	if is_zero_approx(total_length):
		return

	var split_distances := [total_length * BLEND_START, total_length * BLEND_END]
	var points := PackedVector2Array([original[0]])
	var travelled := 0.0
	for i in range(1, original.size()):
		var segment_length := original[i - 1].distance_to(original[i])
		var segment_end := travelled + segment_length
		for distance in split_distances:
			if distance > travelled and distance < segment_end and not is_equal_approx(distance, travelled) and not is_equal_approx(distance, segment_end):
				points.append(original[i - 1].lerp(original[i], (distance - travelled) / segment_length))
		points.append(original[i])
		travelled = segment_end
	line.points = points


func _ready():
	pass
