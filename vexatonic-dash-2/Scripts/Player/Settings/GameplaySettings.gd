extends Resource
class_name GameplaySettings

@export var speed: float = 2.0
@export var gamemode: GameEnums.GAMEMODE = GameEnums.GAMEMODE.Suregi
@export var judge_offset: float = -20
@export var selected_difficulty: int = 1
@export var mirror_mode: bool = false
@export var track_skip: GameEnums.TRACK_SKIP = GameEnums.TRACK_SKIP.Off
@export var newbie_mode: bool = false
@export var always_show_tutorial_prompt: bool = false


func change_difficulty() -> void:
	selected_difficulty = (selected_difficulty + 1) % GameConstants.DIFFICULTY_NAMES.size()


func mirror_y(y: float) -> float:
	return -y if mirror_mode else y
