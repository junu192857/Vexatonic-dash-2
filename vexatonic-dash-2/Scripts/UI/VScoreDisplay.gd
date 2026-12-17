extends RichTextLabel
class_name VScoreDisplay

const SCORE_COLOR := Color("#ff6100")
const PADDING_COLOR := Color("#93431c")


func _ready() -> void:
	add_theme_color_override(&"default_color", SCORE_COLOR)


func set_score(value: int) -> void:
	# 음수는 표시할 때만 0으로 보정하고, 마지막 한 자리와 유효 숫자 안의 0은 밝게 둔다.
	var digits := str(maxi(0, value))
	var padding := "0".repeat(maxi(0, 4 - digits.length()))
	text = "V-SCORE   [color=#%s]%s[/color]%s" % [PADDING_COLOR.to_html(false), padding, digits]
