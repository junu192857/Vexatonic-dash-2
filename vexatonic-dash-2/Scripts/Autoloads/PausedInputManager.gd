extends Node

signal resume_requested
signal restart_requested
signal quit_requested

signal story_advance_requested
signal story_skip_requested
signal story_left_requested
signal story_right_requested

var blocked := false


func _ready() -> void:
	process_mode = PROCESS_MODE_WHEN_PAUSED


func _process(_delta: float) -> void:
	blocked = false


func _input(event: InputEvent) -> void:
	if blocked or not (event is InputEventKey) or not event.pressed or event.is_echo():
		return

	# A/D처럼 여러 화면에서 쓰이는 키도 현재 상태의 동작 하나만 전달한다.
	match GameSession.pause_reason:
		GameSession.PauseReason.INGAME:
			match event.keycode:
				KEY_A: resume_requested.emit()
				KEY_S: restart_requested.emit()
				KEY_D: quit_requested.emit()
		GameSession.PauseReason.STORY:
			match event.keycode:
				KEY_L, KEY_ENTER: story_advance_requested.emit()
				KEY_ESCAPE: story_skip_requested.emit()
				KEY_A: story_left_requested.emit()
				KEY_D: story_right_requested.emit()
