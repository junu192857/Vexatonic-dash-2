extends Node


@export var settingPanelScene: PackedScene
@export var storyManager: Control

var button_array: Array
var index: int
var settingPanel

enum MainMenuState {Main, SettingOpen}
var state : MainMenuState

func _ready():
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	
	button_array = $CanvasLayer/Control/MainMenuButtons.get_children()
	index = 0
	_refresh_selection()
	InputManager.pressed_up.connect(_on_pressed_up)
	InputManager.pressed_down.connect(_on_pressed_down)
	InputManager.pressed_enter.connect(_on_pressed_enter)
	InputManager.pressed_esc.connect(_on_pressed_esc)
	InputManager.pressed_a.connect(open_random_conversation)
	settingPanel = settingPanelScene.instantiate()
	$CanvasLayer/Control.add_child(settingPanel)
	settingPanel.visible = false
	settingPanel.close_setting.connect(close_setting)
	state = MainMenuState.Main
	TransitionOverlay.open()

func _refresh_selection():
	for i in range(button_array.size()):
		if i == index:
			button_array[i].activate()
		else:
			button_array[i].deactivate()


# =================== 메인 메뉴 입력 ===================

func _on_pressed_up():
	if state == MainMenuState.Main:
		index = (index - 1 + button_array.size()) % button_array.size()
		_refresh_selection()

func _on_pressed_down():
	if state == MainMenuState.Main:
		index = (index + 1) % button_array.size()
		_refresh_selection()

func _on_pressed_enter():
	if state == MainMenuState.SettingOpen:
		close_setting()
	else:
		match index:
			0:
				_on_game_start()
			1:
				_on_enter_setting()
			2:
				_on_game_end()
			3:
				open_random_conversation()
			4:
				open_profile()
			5:
				open_statistics()
			_:
				printerr("Main menu Button index not found")

func _on_pressed_esc():
	if state == MainMenuState.SettingOpen:
		close_setting()

# =================== 설정 창 ===================

func _on_game_start():
	if (not PlayerManager.progress.tutorial_played or PlayerManager.gameplay.always_show_tutorial_prompt):
		open_tutorial_warning()
	else:
		go_to_select_song()

func go_to_select_song():
	GameSession.is_tutorial = false
	await TransitionOverlay.close()
	get_tree().change_scene_to_file("res://Scenes/SelectSong.tscn")

func _on_tutorial_start():
	GameSession.is_tutorial = true
	await TransitionOverlay.close()
	get_tree().change_scene_to_file("res://Scenes/RhythmScene.tscn")

func _on_game_end():
	get_tree().quit()

func _on_enter_setting():
	settingPanel._initialize()
	settingPanel.visible = true
	state = MainMenuState.SettingOpen

func open_tutorial_warning():
	if not PlayerManager.progress.tutorial_played:
		PlayerManager.progress.tutorial_played = true
		PlayerManager.save_part(&"progress")
	if (not storyManager._on_select_left.is_connected(_on_tutorial_start)):
		storyManager._on_select_left.connect(_on_tutorial_start)
	if (not storyManager._on_select_right.is_connected(go_to_select_song)):
		storyManager._on_select_right.connect(go_to_select_song)
	storyManager.start_story("res://Scripts/MainMenu/GoTutorial.txt", true)

func close_setting():
	settingPanel.visible = false
	PlayerManager.save_part(&"settings")
	state = MainMenuState.Main

func open_random_conversation():
	if state != MainMenuState.Main:
		return
	var random_int = randi() % 6
	storyManager.start_story("res://Scripts/MainMenu/RandomConversation/%d.txt" % random_int, true)

func open_profile():
	pass
	
func open_statistics():
	pass
