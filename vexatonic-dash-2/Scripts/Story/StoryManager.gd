extends Control

@export var storyHolder: Control
@export var live2d: TextureRect
@export var storyScript: Label
@export var enterLabel: Label
@export var storySpeaker: Label
@export var skipLabel: Label
@export var leftButton: TextureRect
@export var rightButton: TextureRect

@onready var _default_skip_text: String = skipLabel.text

var script_path: String

var script_tween
var script_lines: Array[String] = []
var current_line: int = 0
var is_typing: bool = false
var _can_skip := false
# 원본 파일의 1부터 시작하는 줄 번호. -1은 스토리 전체 종료.
var _skip_target: int = -1

var phases: Array[Callable] = [
	start_explanation,
	quit_story,
	hide_live2D,
	show_live2D
]
const CHARS_PER_SECOND = 30.0

signal story_end
signal _on_select_left
signal _on_select_right

func start_story(path: String, skipable: bool, skip_target: int = -1):
	if GameSession.pause_reason != GameSession.PauseReason.NONE:
		return
	current_line = 0
	script_lines = []
	script_path = path
	visible = true
	initialize()
	_load_script()
	_set_skip(skipable, skip_target)
	start_explanation()

func initialize():
	live2d.texture = load("res://Textures/Sayane_Live2D.png")
	storySpeaker.text = "사야네"

func _load_script():
	var file = FileAccess.open(script_path, FileAccess.READ)
	if file == null:
		return
	# 중간의 빈 줄도 보관해야 에디터의 줄 번호와 스킵 목적지가 일치한다.
	script_lines.assign(file.get_as_text().replace("\r\n", "\n").rstrip("\n").split("\n"))

func _set_skip(skipable: bool, target: int = -1, skip_text: String = "") -> void:
	if skipable and target != -1 and (target <= current_line or target > script_lines.size()):
		push_warning("%s: 잘못된 스킵 목적지 %d행" % [script_path, target])
		skipable = false
	_can_skip = skipable
	_skip_target = target if skipable else -1
	skipLabel.text = skip_text if _can_skip and not skip_text.is_empty() else _default_skip_text
	skipLabel.visible = _can_skip

func _on_skip_requested() -> void:
	if not _can_skip:
		return
	if _skip_target == -1:
		quit_story()
		return

	force_typewrite(storyScript)
	is_typing = false
	if leftButton.visible:
		_hide_buttons()
	current_line = _skip_target - 1
	_show_line()

func _show_line():
	while current_line < script_lines.size() and script_lines[current_line].strip_edges().is_empty():
		current_line += 1
	# 직접 읽거나 ESC로 건너뛰어도 목적지 명령을 실행하기 전에 구간 스킵을 해제한다.
	if _skip_target != -1 and current_line + 1 >= _skip_target:
		_set_skip(false)
	if current_line >= script_lines.size():
		return
	var line = script_lines[current_line]
	var parts = line.split(" ")
	if (parts[0]) == "PHASE":
		current_line += 1
		var index := int(parts[1])
		if (index < 4):
			phases[index].call()
		else:
			match(index):
				4:
					change_live2D("res://Textures/Sayane_Live2D.png" if parts.size() < 3 else parts[2])
				5:
					change_name("버그" if parts.size() < 3 else parts[2])
				6:
					show_buttons(parts[2], parts[3])
				7:
					_parse_skip_phase(parts)
					_show_line()
				_:
					push_error("need more argument for special phase")
		return
	is_typing = true
	typewrite(storyScript, line, line.length() / CHARS_PER_SECOND)
	script_tween.tween_callback(func(): is_typing = false)

# PHASE 7 false / PHASE 7 true [목적지 행] [안내 문구]
# 예: PHASE 7 true 24 건너뛰기[Esc]
func _parse_skip_phase(parts: PackedStringArray) -> void:
	if parts.size() < 3 or parts[2] not in ["true", "false"]:
		push_warning("%s:%d: PHASE 7에는 true 또는 false가 필요합니다." % [script_path, current_line])
		_set_skip(false)
	elif parts[2] == "false":
		_set_skip(false)
	else:
		var target := -1
		var text_start := 3
		while text_start < parts.size() and parts[text_start].is_empty():
			text_start += 1
		if text_start < parts.size() and parts[text_start].is_valid_int():
			target = parts[text_start].to_int()
			text_start += 1
		# 공백이 포함된 문구를 유지하고 뒤에 붙인 주석은 제외한다.
		var text_end := parts.size()
		for i in range(text_start, parts.size()):
			if parts[i].begins_with("#"):
				text_end = i
				break
		_set_skip(true, target, " ".join(parts.slice(text_start, text_end)).strip_edges())

func _on_click():
	if is_typing:
		force_typewrite(storyScript)
		is_typing = false
	else:
		current_line += 1
		_show_line()

func typewrite(label: Label, text: String, duration: float = 1.0):
	label.text = text
	label.visible_characters = 0
	script_tween = create_tween()
	script_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	script_tween.tween_property(label, "visible_characters", text.length(), duration)

func force_typewrite(label: Label):
	if script_tween and script_tween.is_valid():
		script_tween.kill()
	label.visible_characters = -1


func start_explanation():
	if not GameSession.try_pause(GameSession.PauseReason.STORY):
		return
	PausedInputManager.blocked = true
	PausedInputManager.story_advance_requested.connect(_on_click)
	PausedInputManager.story_skip_requested.connect(_on_skip_requested)
	storyHolder.visible = true
	_show_line()

func quit_story():
	if GameSession.pause_reason != GameSession.PauseReason.STORY:
		return
	if PausedInputManager.story_skip_requested.is_connected(_on_skip_requested):
		PausedInputManager.story_skip_requested.disconnect(_on_skip_requested)
	if PausedInputManager.story_advance_requested.is_connected(_on_click):
		PausedInputManager.story_advance_requested.disconnect(_on_click)
	if PausedInputManager.story_left_requested.is_connected(_on_press_select_left):
		PausedInputManager.story_left_requested.disconnect(_on_press_select_left)
	if PausedInputManager.story_right_requested.is_connected(_on_press_select_right):
		PausedInputManager.story_right_requested.disconnect(_on_press_select_right)
	if script_tween and script_tween.is_valid():
		script_tween.kill()
	leftButton.visible = false
	rightButton.visible = false
	storyHolder.visible = false
	InputManager.blocked = true

	GameSession.resume(GameSession.PauseReason.STORY)
	story_end.emit()

func hide_live2D():
	storyHolder.get_node("Live2D").visible = false
	_show_line()

func show_live2D():
	storyHolder.get_node("Live2D").visible = true
	_show_line()

func change_live2D(texture_path: String):
	live2d.texture = load(texture_path)
	show_live2D()

func change_name(speaker: String):
	storySpeaker.text = speaker
	_show_line()

const BUTTON_ENTER_DURATION = 0.06

func show_buttons(leftText: String, rightText: String):
	leftButton.get_node("Label").text = leftText
	rightButton.get_node("Label").text = rightText
	_animate_button_in(leftButton)
	_animate_button_in(rightButton)
	if PausedInputManager.story_advance_requested.is_connected(_on_click):
		PausedInputManager.story_advance_requested.disconnect(_on_click)
	PausedInputManager.story_left_requested.connect(_on_press_select_left)
	PausedInputManager.story_right_requested.connect(_on_press_select_right)

# 버튼이 아래에서 위로 이동하며 0.5배에서 1배로 커지는 등장 연출
func _animate_button_in(button: TextureRect):
	button.pivot_offset = button.size / 2.0
	button.scale = Vector2(0.5, 0.5)
	var target_position = button.position
	button.position = target_position + Vector2(0, button.size.y)
	button.visible = true
	var tween = create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.set_parallel(true)
	tween.tween_property(button, "scale", Vector2(1.0, 1.0), BUTTON_ENTER_DURATION)
	tween.tween_property(button, "position", target_position, BUTTON_ENTER_DURATION)

func _on_press_select_left():
	_hide_buttons()
	_show_line()
	_on_select_left.emit()

func _on_press_select_right():
	_hide_buttons()
	_show_line()
	_on_select_right.emit()

func _hide_buttons():
	leftButton.visible = false
	rightButton.visible = false
	if PausedInputManager.story_left_requested.is_connected(_on_press_select_left):
		PausedInputManager.story_left_requested.disconnect(_on_press_select_left)
	if PausedInputManager.story_right_requested.is_connected(_on_press_select_right):
		PausedInputManager.story_right_requested.disconnect(_on_press_select_right)
	if not PausedInputManager.story_advance_requested.is_connected(_on_click):
		PausedInputManager.story_advance_requested.connect(_on_click)
