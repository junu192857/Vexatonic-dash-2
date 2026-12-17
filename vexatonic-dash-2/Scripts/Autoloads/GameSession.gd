extends Node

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


func is_newbie_mode_active() -> bool:
	return PlayerManager.gameplay.newbie_mode and not is_tutorial and difficulty in [0, 1]
