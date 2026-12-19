extends RichTextLabel
class_name VScoreDisplay

const SCORE_COLOR := Color("#ff6100")
const PADDING_COLOR := Color("#93431c")

@export var show_title := true


func _ready() -> void:
	add_theme_color_override(&"default_color", SCORE_COLOR)


func set_score(value: int) -> void:
	text = ("V-SCORE   " if show_title else "") + format_digits(value)


static func format_digits(value: int, padding_color: Color = PADDING_COLOR) -> String:
	# 음수는 표시할 때만 0으로 보정하고, 마지막 한 자리와 유효 숫자 안의 0은 밝게 둔다.
	var digits := str(maxi(0, value))
	var padding := "0".repeat(maxi(0, 4 - digits.length()))
	if padding.is_empty():
		return digits
	return "[color=#%s]%s[/color]%s" % [padding_color.to_html(), padding, digits]
