extends LongNote
class_name ELongNote


func _ready():
	return

func set_color(color: int):
	body.modulate = Setting.PROCESSED_COLORS[color]

func select_color():
	body.modulate = Setting.SELECTED_COLORS[get_data().color]
