extends Node2D

const EXPLANATION_TRIGGERS = [182.0, 4545.0, 13273.0, 22000.0, 28000.0, 30727.0]
var trigger_index: int = 0
@export var storyManager: Node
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
	instructions = FileAccess.get_file_as_string(INSTRUCTION_PATH).split("\n", false)
	if instructions.size() != EXPLANATION_TRIGGERS.size():
		push_warning("Tutorial instruction count does not match explanation triggers.")
	await get_tree().process_frame
	$TutorialBGMPlayer.play()
	storyManager.start_story(SCRIPT_PATH, false)
	print("starting tutorial..")

func _process(_delta: float) -> void:
	if (!GameSession.is_tutorial):
		return
	if get_tree().paused or trigger_index >= EXPLANATION_TRIGGERS.size():
		return
	if get_parent().time >= EXPLANATION_TRIGGERS[trigger_index]:
		tutorialInstruction.text = instructions[trigger_index].strip_edges() if trigger_index < instructions.size() else ""
		trigger_index += 1
		storyManager.start_explanation()
