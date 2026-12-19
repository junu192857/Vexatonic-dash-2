extends Node2D

const EXPLANATION_TRIGGERS = [182.0, 4545.0, 13273.0, 22000.0, 28000.0, 30727.0]
# The blue note's chart time switches to the yellow hint without pausing.
const INSTRUCTION_TRIGGERS = [182.0, 4545.0, 6545.454590, 13273.0, 22000.0, 28000.0]
var explanation_index: int = 0
var instruction_index: int = 0
@export var storyManager: Node
@export var tutorialControl: Control
@export var tutorialKeyboard: Control
@export var tutorialInstruction: Label

const SCRIPT_PATH = "res://Scripts/Tutorial/script.txt"
const INTRO_END_LINE := 24 # 첫 PHASE 1을 실행해 플레이를 시작한다.
const INSTRUCTION_PATH = "res://Scripts/Tutorial/TutorialInstruction.txt"
var instructions: PackedStringArray = []

# TutorialInstruction.txt의 줄 순서와 같은 단계.
enum Hint { RED, BLUE, YELLOW, HOLD, DOUBLE_BLUE, JUMP }
const HIGHLIGHT_TEXTURE := preload("res://Textures/WhiteLine.jpg")
const RED := Color("#ff3434")
const BLUE := Color("#388aff")
const YELLOW := Color("#ffdf20")
const LIME := Color("#a2ff36")
const PEAK_ALPHA := 0.55
const PULSE_SECONDS := 0.8
const HOLD_SECONDS := PULSE_SECONDS * 2.0

var _highlights: Dictionary[StringName, TextureRect] = {}
var _blink: Tween
var _portrait_home_x: float

func _ready() -> void:
	tutorialInstruction.text = ""
	if (!GameSession.is_tutorial):
		return
	tutorialControl.visible = true
	_portrait_home_x = storyManager.live2d.position.x
	_setup_highlights()
	instructions = FileAccess.get_file_as_string(INSTRUCTION_PATH).split("\n", false)
	if instructions.size() != INSTRUCTION_TRIGGERS.size():
		push_warning("Tutorial instruction count does not match instruction triggers.")
	await get_tree().process_frame
	$TutorialBGMPlayer.play()
	storyManager.start_story(SCRIPT_PATH, true, INTRO_END_LINE)
	print("starting tutorial..")

func _process(_delta: float) -> void:
	if (!GameSession.is_tutorial):
		return
	if GameSession.pause_reason != GameSession.PauseReason.NONE:
		return

	var time_ms: float = get_parent().time
	while instruction_index < INSTRUCTION_TRIGGERS.size() and time_ms >= INSTRUCTION_TRIGGERS[instruction_index]:
		tutorialInstruction.text = instructions[instruction_index].strip_edges() if instruction_index < instructions.size() else ""
		_show_hint(instruction_index)
		instruction_index += 1

	if explanation_index < EXPLANATION_TRIGGERS.size() and time_ms >= EXPLANATION_TRIGGERS[explanation_index]:
		explanation_index += 1
		if explanation_index == EXPLANATION_TRIGGERS.size():
			tutorialInstruction.text = ""
			_clear_hint()
			storyManager.live2d.position.x = _portrait_home_x
			tutorialControl.z_index = 0
		else:
			# 설명 중에도 키보드는 같은 자리에 두고, 사야네가 Space Bar를 가리지 않게 한다.
			storyManager.live2d.position.x = tutorialControl.size.x * 0.23 - storyManager.live2d.size.x * 0.5
			tutorialControl.z_index = storyManager.z_index + 1
		storyManager.start_explanation()


func _setup_highlights() -> void:
	# 테두리를 유지하고, 키의 자식으로 추가된 Label 아래에서만 색을 더한다.
	var material := CanvasItemMaterial.new()
	material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var keys := tutorialKeyboard.find_children("Key*", "TextureRect")
	keys.append(tutorialControl.get_node("KeySpace"))
	for key in keys:
		var overlay := TextureRect.new()
		overlay.name = "Highlight"
		overlay.texture = HIGHLIGHT_TEXTURE
		overlay.material = material
		overlay.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		overlay.self_modulate.a = 0.0
		key.add_child(overlay)
		key.move_child(overlay, 0)
		key.resized.connect(_fit_highlight.bind(key, overlay))
		_fit_highlight(key, overlay)
		_highlights[key.name] = overlay


# 키의 KEEP_ASPECT_CENTERED와 동일한 영역만 채운다. Space Bar의 원본 비율은 4:1이다.
func _fit_highlight(key: TextureRect, overlay: TextureRect) -> void:
	var texture_size := key.texture.get_size()
	var ratio := key.size / texture_size
	overlay.size = (texture_size * minf(ratio.x, ratio.y)).floor()
	overlay.position = ((key.size - overlay.size) * 0.5).floor()


func _clear_hint() -> void:
	if _blink:
		_blink.kill()
		_blink = null
	for overlay in _highlights.values():
		overlay.self_modulate.a = 0.0


func _show_hint(index: int) -> void:
	_clear_hint()
	_blink = create_tween().set_loops()
	_blink.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_blink.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	match index:
		Hint.RED:
			_pulse([&"KeyA"], RED)
			_pulse([&"KeyL"], RED)
		Hint.BLUE:
			_pulse([&"KeyS"], BLUE)
			_pulse([&"KeyK"], BLUE)
		Hint.YELLOW:
			_pulse([&"KeyD"], YELLOW)
			_pulse([&"KeyJ"], YELLOW)
		Hint.HOLD:
			_pulse([&"KeyA"], RED, HOLD_SECONDS)
			_pulse([&"KeyL"], RED, HOLD_SECONDS)
		Hint.DOUBLE_BLUE:
			_pulse([&"KeyS", &"KeyK"], BLUE)
		Hint.JUMP:
			_pulse([&"KeySpace"], LIME)


# 한 번에 넘긴 키들은 동시에, 다음 호출의 키들은 그 뒤에 점멸한다.
func _pulse(keys: Array[StringName], color: Color, duration := PULSE_SECONDS) -> void:
	for key in keys:
		_highlights[key].self_modulate = Color(color, 0.0)
	for alpha in [PEAK_ALPHA, 0.0]:
		for i in keys.size():
			if i > 0:
				_blink.parallel()
			_blink.tween_property(_highlights[keys[i]], "self_modulate:a", alpha, duration * 0.5)
