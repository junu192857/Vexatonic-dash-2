extends Note
class_name LongNote

var is_holding_left := false
var is_holding_right := false
# 초보자 모드: A/L/S/K/D/J 각 키의 홀드 참여 여부를 6비트로 독립 관리.
var holding_keys: int = 0
var hold_paint_from: float = 0.0
var hold_paint_until: float = 0.0
var last_press_start: float = 0.0
var total_pressed_time: float = 0.0
var visual_finalized: bool = false
var target_visual_connector: Connector = null

# 동타 보정용 입력 비트마스크. 일반 모드: 좌/우, 초보자 모드: A/L/S/K/D/J.
# 시작 판정 전까지 누르고 있는 키만 저장한다.
var previously_clicked: int = 0



func set_target_connector(connector: Connector):
	target_visual_connector = connector

func start_hold(is_left: bool, time: float, start_adjust: bool, key_index: int = -1) -> void:
	var before = is_holding_anyway()
	if key_index >= 0:
		holding_keys |= 1 << key_index
	elif is_left:
		is_holding_left = true
	else:
		is_holding_right = true
	if (not before and is_holding_anyway()):
		last_press_start = get_data().time if start_adjust else time
		hold_paint_from = target_visual_connector.c_start_time if start_adjust else time
		update_visual_polygon(time)


func apply_previous_clicks(key_index: int = -1) -> void:
	if key_index >= 0:
		holding_keys |= previously_clicked
	else:
		is_holding_left = is_holding_left or (previously_clicked & 1) != 0
		is_holding_right = is_holding_right or (previously_clicked & 2) != 0
	previously_clicked = 0

func release_hold(is_left: bool, time: float, key_index: int = -1) -> void:
	var before = is_holding_anyway()
	if key_index >= 0:
		holding_keys &= ~(1 << key_index)
	elif is_left:
		is_holding_left = false
	else:
		is_holding_right = false
	if before and not is_holding_anyway() and not end_judged:
		finalize_hold_time(time)

func finalize_hold_time(end_time: float) -> void:
	last_press_start = clamp(last_press_start, get_data().time, get_data().end_time)
	end_time = clamp(end_time, get_data().time, get_data().end_time)
	
	var pressed_time = end_time - last_press_start
	if (pressed_time > 0.0):
		total_pressed_time += end_time - last_press_start
		

func get_is_holding(is_left: bool, key_index: int = -1) -> bool:
	if key_index >= 0:
		return (holding_keys & (1 << key_index)) != 0
	return is_holding_left if is_left else is_holding_right

func is_holding_anyway() -> bool:
	return is_holding_left or is_holding_right or holding_keys != 0

func update_visual_polygon(time: float):
	while (target_visual_connector != null and target_visual_connector.c_end_time < time):
		target_visual_connector = find_child_connector()
	if (target_visual_connector):
		target_visual_connector.make_new_polygon()

func update_hold_visual(to_time: float) -> void:
	var move_to_new_connector = false
	
	if (not is_holding_anyway() or end_judged):
		return
	
	while (target_visual_connector != null and to_time > target_visual_connector.c_end_time):
		target_visual_connector.paint_range(hold_paint_from, target_visual_connector.c_end_time)
		hold_paint_from = target_visual_connector.c_end_time
		target_visual_connector = find_child_connector()
		move_to_new_connector = true
	if (target_visual_connector != null and move_to_new_connector):
		target_visual_connector.make_new_polygon()
	
	if target_visual_connector == null or visual_finalized:
		return

	target_visual_connector.paint_range(hold_paint_from, to_time)


func update_last_hold_visual():
	while (target_visual_connector != null):
		target_visual_connector.paint_range(hold_paint_from, target_visual_connector.c_end_time)
		hold_paint_from = target_visual_connector.c_end_time
		target_visual_connector = find_child_connector()
		if (target_visual_connector != null):
			target_visual_connector.make_new_polygon()
	visual_finalized = true
	return
	

func find_child_connector():
	var child_connector = null
	for child in target_visual_connector.get_children():
		if child is Connector:
			child_connector = child
	return child_connector

func process_connector_miss():
	var connector = target_visual_connector
	while (target_visual_connector != null):
		target_visual_connector.polygon.modulate = GameColors.MISSED_COLORS[get_data().color]
		target_visual_connector = find_child_connector()
