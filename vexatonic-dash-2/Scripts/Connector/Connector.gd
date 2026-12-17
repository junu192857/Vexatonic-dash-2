extends Node2D
class_name Connector

var polygon:Polygon2D
var connector_line: Line2D

var data:ConnectorData
var lane
var c_start_time: float
var c_end_time: float
var processed_polygon: Polygon2D


func set_connector_data(p_color:int, start_time, end_time, p_lane: Lane, first: bool) -> float:
	c_start_time = start_time
	lane = p_lane
	var calculated_delta_y: float = 0.0
	var start_height
	if p_lane != null:
		start_height = PlayerManager.gameplay.mirror_y(p_lane.get_height(PositionCalculator.get_time_from_posx(PositionCalculator.get_posx_from_time(start_time) - GameConstants.NOTE_WIDTH))) if first else \
					   PlayerManager.gameplay.mirror_y(p_lane.get_height(start_time))

# 다음 keyframe이 나오기 전까지만 찍도록 end_time 조정
		for kf in p_lane.keyframes:
			if kf.kf.x > start_time:
				if kf.kf.x >= end_time: #이게 마지막 connector인 경우.
					calculated_delta_y = PlayerManager.gameplay.mirror_y(p_lane.get_height(end_time)) - start_height
				else: # 앞으로 connector가 더 나오는 경우.
					calculated_delta_y = PlayerManager.gameplay.mirror_y(kf.kf.y) - start_height
					end_time = kf.kf.x
				break
	c_end_time = end_time
	data = ConnectorData.new(p_color, PositionCalculator.get_posx_from_time(end_time) - PositionCalculator.get_posx_from_time(start_time), calculated_delta_y)
	return end_time

func _ready():
	polygon = $Polygon2D
	connector_line = $ConnectorLine
	var half_height = GameConstants.HALF_CONNECTOR_HEIGHT * PlayerManager.display.note_width_scale()
	var outline := PackedVector2Array([
		Vector2(0,-half_height), #좌상
		Vector2(data.length,-half_height+data.delta_y), #우상
		Vector2(data.length,half_height+data.delta_y), #우하
		Vector2(0,half_height) #좌하
	])
	polygon.polygon = outline
	connector_line.points = PackedVector2Array([
		outline[0], outline[1], outline[2], outline[3], outline[0]
	])
	polygon.uv = PackedVector2Array([
		Vector2(0,0),
		Vector2(502,0),
		Vector2(502,502),
		Vector2(0,502)
	])
	set_color()
	
func set_color():
	if (data.color == -1):
		polygon.modulate = Color(1,1,1)
		connector_line.modulate = Color(1,1,1)
	else:
		polygon.modulate = GameColors.UNPROCESSED_COLORS[data.color]
		connector_line.modulate = GameColors.LINE_COLORS[data.color]


func make_new_polygon():
	processed_polygon = Polygon2D.new()
	add_child(processed_polygon)
	processed_polygon.z_index = 1
	processed_polygon.visible = false

func paint_range(from_time: float, to_time: float) -> void:
	if (data.color == -1):
		return
	if processed_polygon == null:
		return
	
	var local_start_x = clamp(PositionCalculator.get_posx_from_time(from_time) - PositionCalculator.get_posx_from_time(c_start_time), 0.0, data.length)
	var local_end_x   = clamp(PositionCalculator.get_posx_from_time(to_time) - PositionCalculator.get_posx_from_time(c_start_time), 0.0, data.length)
	if local_end_x <= local_start_x or data.length <= GameConstants.EPSILON:
		processed_polygon.visible = false
	else:
		var half_height = GameConstants.HALF_CONNECTOR_HEIGHT * PlayerManager.display.note_width_scale()
		var y_start = (local_start_x / data.length) * data.delta_y
		var y_end   = (local_end_x   / data.length) * data.delta_y
		processed_polygon.polygon = PackedVector2Array([
			Vector2(local_start_x, y_start - half_height),
			Vector2(local_end_x,   y_end   - half_height),
			Vector2(local_end_x,   y_end   + half_height),
			Vector2(local_start_x, y_start + half_height),
		])
		processed_polygon.color = GameColors.PROCESSED_COLORS[data.color]
		processed_polygon.visible = true
