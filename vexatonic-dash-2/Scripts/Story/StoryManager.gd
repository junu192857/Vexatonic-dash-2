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

const StoryScript := preload("res://Scripts/Story/StoryScript.gd")
var _story := StoryScript.new()
var _next_id := StoryScript.END_ID
var script_path: String
var script_tween: Tween
var is_typing: bool = false
var _can_skip := false
var _skip_target := StoryScript.END_ID

const CHARS_PER_SECOND = 30.0

signal story_end
signal _on_select_left
signal _on_select_right

func start_story(path: String, skipable: bool, skip_target: int = -1):
	if GameSession.pause_reason != GameSession.PauseReason.NONE:
		return
	_next_id = StoryScript.END_ID
	if not _story.load_file(path):
		return
	_next_id = StoryScript.START_ID
	script_path = path
	visible = true
	initialize()
	_set_skip(skipable, skip_target)
	start_explanation()

func initialize():
	live2d.texture = load("res://Textures/Sayane_Live2D.png")
	storySpeaker.text = "사야네"

func _set_skip(skipable: bool, target: int = -1, skip_text: String = "") -> void:
	if skipable and target != StoryScript.END_ID and not _story.entries.has(target):
		push_warning("%s: 존재하지 않는 스킵 목적지 ID %d" % [script_path, target])
		skipable = false
	_can_skip = skipable
	_skip_target = target if skipable else StoryScript.END_ID
	skipLabel.text = skip_text if _can_skip and not skip_text.is_empty() else _default_skip_text
	skipLabel.visible = _can_skip

func _on_skip_requested() -> void:
	if not _can_skip:
		return
	if _skip_target == StoryScript.END_ID:
		quit_story()
		return

	force_typewrite(storyScript)
	is_typing = false
	if leftButton.visible:
		_hide_buttons()
	_next_id = _skip_target
	_show_line()

# 입력을 기다리는 대사, 선택지, PHASE 1에서도 다음에 실행할 ID를 기억한다.
func _show_line() -> void:
	var remaining := _story.entries.size()
	while _next_id != StoryScript.END_ID:
		if remaining == 0:
			push_error("%s: 입력 대기 없이 PHASE 명령이 반복됩니다. ID %d" % [script_path, _next_id])
			_next_id = StoryScript.END_ID
			break
		remaining -= 1
		if _next_id == _skip_target:
			_set_skip(false)
		var entry := _story.entries[_next_id]
		_next_id = entry.next_id
		match entry.phase:
			-1:
				is_typing = true
				typewrite(storyScript, entry.text, entry.text.length() / CHARS_PER_SECOND)
				script_tween.tween_callback(func(): is_typing = false)
				return
			0:
				# 이미 설명이 열린 상태이므로 다음 ID로 진행한다.
				continue
			1:
				quit_story()
				return
			2, 3:
				live2d.visible = entry.phase == 3
			4:
				live2d.texture = load(entry.args[0] if not entry.args.is_empty() else "res://Textures/Sayane_Live2D.png")
				live2d.visible = true
			5:
				storySpeaker.text = entry.args[0] if not entry.args.is_empty() else "버그"
			6:
				show_buttons(entry.args[0], entry.args[1])
				return
			7:
				var skip_text := entry.args[1] if entry.args.size() > 1 else ""
				_set_skip(entry.args[0] == "true", entry.skip_target, skip_text)
	quit_story()


func _on_click():
	if is_typing:
		force_typewrite(storyScript)
		is_typing = false
	else:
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
	if _next_id == StoryScript.END_ID:
		return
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
