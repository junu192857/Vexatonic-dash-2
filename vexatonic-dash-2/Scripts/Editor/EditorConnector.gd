extends Connector
class_name EConnector


#var data:ConnectorData
var start_keyframe: Keyframe
var end_keyframe: Keyframe

func _ready():
	data = ConnectorData.new(-1, 24, 0)
	polygon = $Polygon2D
	connector_line = $ConnectorLine
	polygon.uv = PackedVector2Array([
		Vector2(0,0),
		Vector2(240,0),
		Vector2(240,500),
		Vector2(0,500)
	])
	polygon.modulate = Color(1,1,1)
	set_polygon_dynamically()

func set_polygon_dynamically():
	var outline := PackedVector2Array([
		Vector2(0,-GameConstants.HALF_CONNECTOR_HEIGHT), #좌상
		Vector2(data.length,-GameConstants.HALF_CONNECTOR_HEIGHT+data.delta_y), #우상
		Vector2(data.length,GameConstants.HALF_CONNECTOR_HEIGHT+data.delta_y), #우하
		Vector2(0,GameConstants.HALF_CONNECTOR_HEIGHT) #좌하
	])
	polygon.polygon = outline
	connector_line.points = PackedVector2Array([
		outline[0], outline[1], outline[2], outline[3], outline[0]
	])

func set_data_from_keyframes():
	var start_pos = Vector2(PositionCalculator.get_posx_from_time(start_keyframe.kf.x), start_keyframe.kf.y)
	var end_pos = Vector2(PositionCalculator.get_posx_from_time(end_keyframe.kf.x), end_keyframe.kf.y)
	global_position = start_pos
	set_data(start_pos, end_pos)
	
func set_data(start_pos: Vector2, end_pos: Vector2):
	data.set_length(end_pos.x - start_pos.x)
	data.set_delta_y(end_pos.y - start_pos.y)
	set_polygon_dynamically()

func get_end_pos(start_pos:Vector2):
	return start_pos + Vector2(data.length, data.delta_y)

func set_editor_values(p_lane: Lane, s_keyframe: Keyframe, e_keyframe: Keyframe):
	lane = p_lane
	start_keyframe = s_keyframe
	end_keyframe = e_keyframe
	
func set_editor_color(color: int):
	polygon.modulate = Color(1,1,1) if color == -1 else GameColors.PROCESSED_COLORS[color]
	connector_line.modulate = Color(1,1,1) if color == -1 else GameColors.LINE_COLORS[color]
