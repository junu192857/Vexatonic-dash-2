extends Resource
class_name DisplaySettings

@export var score_display: GameEnums.SCORE_DISPLAY = GameEnums.SCORE_DISPLAY.Decreasing
@export var vexatonic_display: GameEnums.JUDGEMENT_DISPLAY = GameEnums.JUDGEMENT_DISPLAY.All
@export var sparklic_display: GameEnums.JUDGEMENT_DISPLAY = GameEnums.JUDGEMENT_DISPLAY.All
@export var wild_display: GameEnums.JUDGEMENT_DISPLAY = GameEnums.JUDGEMENT_DISPLAY.All
@export var combo_display: bool = true
@export var cover1: int = 0
@export var cover2: int = 0
@export var same_time_note_line: bool = false
@export var suregi_connector_display: GameEnums.SUREGI_CONNECTOR_DISPLAY = GameEnums.SUREGI_CONNECTOR_DISPLAY.Previous
@export var note_width: int = 1


func note_width_scale() -> float:
	return 0.9 + note_width * 0.1
