extends Node

enum PauseReason { NONE, INGAME, STORY }

var _pause_reason := PauseReason.NONE
var pause_reason: PauseReason:
	get: return _pause_reason

# 튜토리얼의 일시적인 변경은 플레이어 설정에 기록하지 않는다.
var is_tutorial := false
var selected_chart_dir := ""

var speed: float:
	get: return 1.0 if is_tutorial else PlayerManager.gameplay.speed

var gamemode: GameEnums.GAMEMODE:
	get: return GameEnums.GAMEMODE.Normal_Character if is_tutorial else PlayerManager.gameplay.gamemode

var difficulty: int:
	get: return 0 if is_tutorial else PlayerManager.gameplay.selected_difficulty


func _ready() -> void:
	PlayerManager.player_changed.connect(_reset)


func _reset() -> void:
	selected_chart_dir = ""
	is_tutorial = false


# 트리 정지와 입력 상태를 함께 바꾸고, 다른 사유의 정지를 덮어쓰거나 해제하지 않는다.
func try_pause(reason: PauseReason) -> bool:
	if reason == PauseReason.NONE or _pause_reason != PauseReason.NONE:
		return false
	_pause_reason = reason
	get_tree().paused = true
	return true


func resume(reason: PauseReason) -> void:
	if reason == PauseReason.NONE or _pause_reason != reason:
		return
	_pause_reason = PauseReason.NONE
	get_tree().paused = false


func is_newbie_mode_active() -> bool:
	return PlayerManager.gameplay.newbie_mode and not is_tutorial and difficulty in [0, 1]
