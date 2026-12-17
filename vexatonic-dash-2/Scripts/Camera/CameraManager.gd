extends Node2D

@onready var camera = $Camera2D

var triggers: Array[Trigger]

# 트리거별 누적 적용값 추적 (보간 계산용)
# { trigger_index -> progress(0.0~1.0) }
var _trigger_progress: Array[float]

# 트리거 시작 시점의 초기값 스냅샷
# { trigger_index -> initial_value }
var _trigger_initial: Array[float]

var triggered_delta_position : Vector2
var temp_delta_position: Vector2

var triggered_delta_zoom: float = 1.0
var temp_delta_zoom: float = 0.0
var triggered_zoom: bool = false

var triggered_delta_time: float = 0.0
var temp_delta_time: float = 0.0

var triggered_delta_rotation: float = 0.0
var temp_delta_rotation: float = 0.0

var _initialized: bool = false
var earliest_remaining_trigger: int = 0

func _ready() -> void:
	set_camera_position()

func set_triggers(p_triggers: Array[Trigger]) -> void:
	triggers = p_triggers
	_trigger_progress.resize(triggers.size())
	_trigger_progress.fill(0.0)
	_trigger_initial.resize(triggers.size())
	_trigger_initial.fill(0.0)
	_initialized = false

func set_camera_zoom():
	camera.zoom = Vector2.ONE * (triggered_delta_zoom + temp_delta_zoom)

func set_camera_position():
	if (GameSession.gamemode == GameEnums.GAMEMODE.Suregi):
		camera.rotation = deg_to_rad(90)
		var vp_height = get_viewport().get_visible_rect().size.y / camera.zoom.y
		camera.position = Vector2(vp_height * 0.2, 0.0)
	else:
		var vp = get_viewport().get_visible_rect().size.x / camera.zoom.x
		camera.position = Vector2(vp * 0.3, 0.0)

# RhythmManager가 매 프레임 호출
func move(time: float) -> void:
	_apply_triggers(time)
	if (triggered_zoom):
		set_camera_zoom()
		set_camera_position()
	var effective_time = time + triggered_delta_time + temp_delta_time
	position = Vector2(PositionCalculator.get_posx_from_time(effective_time), 0.0) + triggered_delta_position + temp_delta_position
	rotation = triggered_delta_rotation + temp_delta_rotation
	
func _apply_triggers(time: float) -> void:
	if triggers.is_empty():
		return

	# 첫 프레임: 현재 camera 상태를 초기값으로 스냅샷
	if not _initialized:
		for i in range(triggers.size()):
			_snapshot_initial(i)
		_initialized = true
	
	temp_delta_position = Vector2.ZERO
	temp_delta_zoom = 0.0
	triggered_zoom = false
	temp_delta_time = 0.0
	temp_delta_rotation = 0.0
	
	for i in range(earliest_remaining_trigger, triggers.size()):
		var tr: Trigger = triggers[i]

		if time < tr.start: #아직 시작하지 않은 트리거
			break

		var prev_progress = _trigger_progress[i]
		var new_progress: float
		
		
		
		if tr.t <= 0.0:
			new_progress = 1.0
		else:
			new_progress = clampf((time - tr.start) / tr.t, 0.0, 1.0)

		if new_progress == prev_progress and new_progress == 1.0: # 끝난 트리거
			if (i == earliest_remaining_trigger):
				earliest_remaining_trigger += 1
			continue

		_trigger_progress[i] = new_progress
		match tr.type:
			Trigger.TYPE.Move:
				var move_c = PlayerManager.gameplay.mirror_y(tr.c)
				if (new_progress == 1.0):
					triggered_delta_position.y += move_c
				else:
					temp_delta_position.y += move_c * new_progress


			Trigger.TYPE.Rotate:
				var delta_rad = deg_to_rad(tr.c)
				if (new_progress == 1.0):
					triggered_delta_rotation += delta_rad
				else:
					temp_delta_rotation += delta_rad * new_progress

			Trigger.TYPE.Zoom:
				if (new_progress == 1.0):
					triggered_delta_zoom += tr.c
				else:
					temp_delta_zoom += tr.c * new_progress
				triggered_zoom = true

			Trigger.TYPE.MoveX:
				if (new_progress == 1.0):
					triggered_delta_time += tr.c
				else:
					temp_delta_time += tr.c * new_progress


func _snapshot_initial(i: int) -> void:
	var tr: Trigger = triggers[i]
	match tr.type:
		Trigger.TYPE.Move:
			_trigger_initial[i] = position.y
		Trigger.TYPE.Rotate:
			_trigger_initial[i] = 0.0
		Trigger.TYPE.Zoom:
			_trigger_initial[i] = camera.zoom.x
		Trigger.TYPE.MoveX:
			_trigger_initial[i] = 0.0


# 판정선 중앙 위치 반환 (Camera2D 로컬 좌표)
func _get_rotation_pivot() -> Vector2:
	var vp = get_viewport().get_visible_rect().size
	if GameSession.gamemode == GameEnums.GAMEMODE.Suregi:
		return Vector2(vp.x * 0.5 / camera.zoom.x, vp.y * 0.7 / camera.zoom.y)
	else:
		return Vector2(vp.x * 0.2 / camera.zoom.x, vp.y * 0.5 / camera.zoom.y)

# 일시정지 되감기 전용: move()/_apply_triggers()의 누적 상태(단조증가 가정)를 건드리지 않고
# 임의 시점(과거로도 이동 가능)의 카메라 상태를 매번 처음부터 다시 계산해서 그대로 적용
func scrub_to(time: float) -> void:
	var delta_y = 0.0
	var zoom = 1.0
	var delta_time = 0.0
	var delta_rotation = 0.0
	for tr in triggers:
		if time < tr.start:
			continue
		var progress = 1.0 if tr.t <= 0.0 else clampf((time - tr.start) / tr.t, 0.0, 1.0)
		match tr.type:
			Trigger.TYPE.Move:
				delta_y += PlayerManager.gameplay.mirror_y(tr.c) * progress
			Trigger.TYPE.Rotate:
				delta_rotation += deg_to_rad(tr.c) * progress
			Trigger.TYPE.Zoom:
				zoom += tr.c * progress
			Trigger.TYPE.MoveX:
				delta_time += tr.c * progress
	camera.zoom = Vector2.ONE * zoom
	set_camera_position()
	rotation = delta_rotation
	var effective_time = time + delta_time
	position = Vector2(PositionCalculator.get_posx_from_time(effective_time), delta_y)

# scrub_to() 사용 후, 정상 진행(move())을 재개하기 전에 호출: 단조증가 누적 상태를 초기화해서
# 다음 move() 호출부터 현재 트리거 목록을 처음부터 다시 정확히 재계산하도록 함
func reset_trigger_state() -> void:
	_trigger_progress.fill(0.0)
	earliest_remaining_trigger = 0
	_initialized = false
	triggered_delta_position = Vector2.ZERO
	temp_delta_position = Vector2.ZERO
	triggered_delta_zoom = 1.0
	temp_delta_zoom = 0.0
	triggered_zoom = false
	triggered_delta_time = 0.0
	temp_delta_time = 0.0
	triggered_delta_rotation = 0.0
	temp_delta_rotation = 0.0
