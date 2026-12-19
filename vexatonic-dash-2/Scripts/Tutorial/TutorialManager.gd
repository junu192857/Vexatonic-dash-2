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
const INSTRUCTION_PATH = "res://Scripts/Tutorial/TutorialInstruction.txt"
var instructions: PackedStringArray = []

const CHARS_PER_SECOND = 30.0

func _ready() -> void:
	tutorialInstruction.text = ""
	if (!GameSession.is_tutorial):
		return
	tutorialControl.visible = true
	instructions = FileAccess.get_file_as_string(INSTRUCTION_PATH).split("\n", false)
	if instructions.size() != INSTRUCTION_TRIGGERS.size():
		push_warning("Tutorial instruction count does not match instruction triggers.")
	await get_tree().process_frame
	$TutorialBGMPlayer.play()
	storyManager.start_story(SCRIPT_PATH, false)
	print("starting tutorial..")

func _process(_delta: float) -> void:
	if (!GameSession.is_tutorial):
		return
	if GameSession.pause_reason != GameSession.PauseReason.NONE:
		return

	var time_ms: float = get_parent().time
	while instruction_index < INSTRUCTION_TRIGGERS.size() and time_ms >= INSTRUCTION_TRIGGERS[instruction_index]:
		tutorialInstruction.text = instructions[instruction_index].strip_edges() if instruction_index < instructions.size() else ""
		instruction_index += 1

	if explanation_index < EXPLANATION_TRIGGERS.size() and time_ms >= EXPLANATION_TRIGGERS[explanation_index]:
		explanation_index += 1
		if explanation_index == EXPLANATION_TRIGGERS.size():
			tutorialInstruction.text = ""
		storyManager.start_explanation()
