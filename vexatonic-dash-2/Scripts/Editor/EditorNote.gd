extends Note
class_name ENote


func _ready():
	return

func set_editor_line(adjusted: bool, color: int):
	if adjusted and not is_marker:
		line.modulate = GameColors.ADJUSTED_LINE_COLORS[color]
	else:
		line.modulate = GameColors.LINE_COLORS[color]

func set_color(color: int):
	body.modulate = GameColors.PROCESSED_COLORS[color]

func select_color():
	body.modulate = GameColors.SELECTED_COLORS[get_data().color]
