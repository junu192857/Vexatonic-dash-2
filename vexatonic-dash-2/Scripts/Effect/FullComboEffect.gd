class_name FullComboEffect
extends Control

@onready var title: Label = $FullComboText
@onready var shadow: Label = $FullComboText/FullComboShadow
@onready var dots: CPUParticles2D = $Dots
@onready var flash: ColorRect = $Flash

var _flash_tween: Tween


func play() -> void:
	show()
	queue_redraw()
	_emit_dots()
	flash.modulate.a = 1.0
	_flash_tween = create_tween()
	_flash_tween.tween_property(flash, "modulate:a", 0.0, 0.85) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func stop() -> void:
	hide()
	# RhythmManager가 씬 초기화 중 자식 노드의 _ready()보다 먼저 호출할 수 있다.
	if not is_node_ready():
		return
	if _flash_tween:
		_flash_tween.kill()
		_flash_tween = null
	dots.emitting = false


func _text_size() -> Vector2:
	var font := title.get_theme_font("font")
	return font.get_string_size(title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, title.get_theme_font_size("font_size"))


func _draw() -> void:
	# 글자 모양을 따라 넓은 하늘색 후광부터 안쪽의 밝은 테두리까지 겹친다.
	var font := title.get_theme_font("font")
	var font_size := title.get_theme_font_size("font_size")
	var baseline := title.position + (title.size - _text_size()) * 0.5
	baseline.y += font.get_ascent(font_size)
	for i in range(8, 0, -1):
		var glow := Color(0.05, 0.68, 1.0, 0.016 * (9 - i))
		draw_string_outline(font, baseline, title.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
			font_size, 8 + i * 6, glow)


func _emit_dots() -> void:
	# 글자 둘레에서 바깥쪽을 향해 발산하도록 시작점과 방향을 함께 지정한다.
	var extent := _text_size() * Vector2(0.5, 0.35)
	var points := PackedVector2Array()
	var normals := PackedVector2Array()
	for side in [-1.0, 1.0]:
		for i in 80:
			var x := remap(i, 0, 79, -1.0, 1.0)
			points.append(Vector2(x * extent.x, side * extent.y))
			normals.append(Vector2(x * 0.75, side).normalized())
	dots.position = title.get_rect().get_center()
	dots.emission_points = points
	dots.emission_normals = normals
	dots.restart()
