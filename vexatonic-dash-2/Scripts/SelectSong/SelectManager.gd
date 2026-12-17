extends Node2D

@export var songSelectionHolder: Control
@export var leftmostSongHolder: SongHolder
@export var leftSongHolder: SongHolder
@export var middleSongHolder: SongHolder
@export var rightSongHolder: SongHolder
@export var rightmostSongHolder: SongHolder
@export var songDataHolder: SongDataHolder
@export var settingHolder: SettingHolder
@onready var _song_holders: Array[SongHolder] = [
	leftmostSongHolder, leftSongHolder, middleSongHolder, rightSongHolder, rightmostSongHolder
]
@onready var difficultyRect: TextureRect = $CanvasLayer/Control/DifficultyRect
@export var startButton : TextureRect
@onready var _start_ready_glow: TextureRect = startButton.get_node("ReadyGlow")
@onready var _start_ready_animation: AnimationPlayer = _start_ready_glow.get_node("AnimationPlayer")


@export var settingPanelScene: PackedScene
var settingPanel

@export_group("V Rank Gradients", "v_rank_")
@export var v_rank_easy: GradientTexture2D
@export var v_rank_hard: GradientTexture2D
@export var v_rank_vex: GradientTexture2D
## 0이면 그라데이션 원색을, 1이면 기존 배관 명암을 전부 적용한다.
@export_range(0.0, 1.0, 0.01) var v_rank_pipe_shading := 1.0
## 원래 그라데이션에서 진해졌다가 돌아오기까지 걸리는 시간(초).
@export_range(0.5, 6.0, 0.1, "suffix:s") var v_rank_pulse_period := 2.0
## 가장 진할 때 일반 페인트 색을 섞는 비율. 0이면 그라데이션을 고정한다.
@export_range(0.0, 1.0, 0.01) var v_rank_pulse_strength := 0.9
@export_group("")

@onready var musicPlayer: AudioStreamPlayer = $MusicPlayer
@onready var newbie_story: Control = $CanvasLayer/StoryControl

enum NewbieWarning { None, Vex, TrackSkip }
const NEWBIE_VEX_STORY = "res://Scripts/SelectSong/NewbieVexWarning.txt"
const NEWBIE_TRACK_SKIP_STORY = "res://Scripts/SelectSong/NewbieTrackSkipWarning.txt"
var newbie_warning: NewbieWarning = NewbieWarning.None

const DIFFICULTY_COLORS: Array[Color] = [
  Color(0.6, 1.0, 0.4),
  Color(1.0, 0.65, 0.2),
  Color(0.8, 0.4, 1.0),
]

const DIFFICULTY_BORDER_COLORS: Array[Color] = [
  Color(0.2, 1.0, 0.0),
  Color(1.0, 0.3, 0.0),
  Color(0.6, 0.0, 1.0),
]

var setting_open: bool = false
var is_animating: bool = false
var slide_tween: Tween
var slide_origin_x: float
var slide_dir_pending: int

const CHARTS_DIR = "user://Charts"

var song_list: Array[LevelMetaData] = []
var current_index: int = 0

var can_start: bool = false
var is_leaving: bool = false

func _ready() -> void:
	InputManager.pressed_a.connect(_on_move_left)
	InputManager.pressed_d.connect(_on_move_right)
	InputManager.pressed_tab.connect(_on_change_difficulty)
	InputManager.pressed_enter.connect(_on_game_start)
	InputManager.pressed_down.connect(func(): if not setting_open: settingHolder.select_next())
	InputManager.pressed_up.connect(func(): if not setting_open: settingHolder.select_prev())
	InputManager.pressed_left.connect(func(): if not setting_open: settingHolder.change_value(false))
	InputManager.pressed_right.connect(func(): if not setting_open: settingHolder.change_value(true))
	InputManager.pressed_f10.connect(_on_enter_setting)
	InputManager.pressed_esc.connect(_on_return_to_main)

	GameSession.is_tutorial = false
	newbie_story._on_select_left.connect(_on_newbie_warning_cancel)
	newbie_story._on_select_right.connect(_on_newbie_warning_confirm)

	settingPanel = settingPanelScene.instantiate()
	$CanvasLayer/Control.add_child(settingPanel)
	settingPanel.visible = false
	settingPanel.close_setting.connect(close_setting)
	TransitionOverlay.open()

	_ensure_user_charts()
	_scan_charts()
	if song_list.is_empty():
		return
	if GameSession.selected_chart_dir != "":
		for i in range(song_list.size()):
			if CHARTS_DIR + "/" + song_list[i].name == GameSession.selected_chart_dir:
				current_index = i
				break
	_refresh_all()
	_play_current_song_music()

func _ensure_user_charts():
	# user://Charts가 이미 있으면 건너뜀
	#if DirAccess.open("user://Charts") != null:
	#	return
	DirAccess.make_dir_recursive_absolute("user://Charts")

	# res://Charts의 폴더 목록을 index.txt로 읽기
	var index_file = FileAccess.open("res://Charts/index.txt", FileAccess.READ)
	if index_file == null:
		return

	while not index_file.eof_reached():
		var folder = index_file.get_line().strip_edges()
		if folder.is_empty():
			continue

		var src = "res://Charts/" + folder
		var dst = "user://Charts/" + folder
		DirAccess.make_dir_recursive_absolute(dst)

		# METADATA.txt 복사
		_copy_file(src + "/METADATA.txt", dst + "/METADATA.txt")

		# 난이도 파일 복사
		for diff in GameConstants.DIFFICULTY_NAMES:
			var fname = diff + ".txt"
			if FileAccess.file_exists(src + "/" + fname):
				_copy_file(src + "/" + fname, dst + "/" + fname)

		# 음악 파일 복사 (METADATA에서 경로 읽기)
		var meta = LevelMetaData.new()
		ChartParser.parse_metadata(dst, meta)
		if meta.music_path != "":
			_copy_file(src + "/" + meta.music_path, dst + "/" + meta.music_path)

func _copy_file(src: String, dst: String):
	var data = FileAccess.get_file_as_bytes(src)
	if data.size() == 0:
		return
	var f = FileAccess.open(dst, FileAccess.WRITE)
	if f:
		f.store_buffer(data)

func _scan_charts():
	var index_file = FileAccess.open("res://Charts/index.txt", FileAccess.READ)
	if index_file == null:
		push_error("Cannot open res://Charts/index.txt")
		return
	while not index_file.eof_reached():
		var folder = index_file.get_line().strip_edges()
		if folder.is_empty():
			continue
		var metadata = LevelMetaData.new()
		ChartParser.parse_metadata(CHARTS_DIR + "/" + folder, metadata)
		if metadata.name != "":
			song_list.append(metadata)

func _get_metadata(offset: int) -> LevelMetaData:
	var size = song_list.size()
	return song_list[(current_index + offset + size) % size]

func _refresh_holders() -> void:
	var diff := PlayerManager.gameplay.selected_difficulty
	for i in _song_holders.size():
		var meta := _get_metadata(i - 2)
		var record := PlayerManager.records.find(CHARTS_DIR + "/" + meta.name, diff)
		var rank := record.rank if record != null else GameEnums.Rank.None
		_song_holders[i].set_song_metadata(meta, diff, rank)

func _refresh_difficulty():
	var diff = PlayerManager.gameplay.selected_difficulty
	difficultyRect.set_gradient_texture(diff)
	difficultyRect.get_node("Difficulty").text = GameConstants.DIFFICULTY_NAMES[diff]
	songSelectionHolder.modulate = DIFFICULTY_COLORS[diff]
	var border_color := DIFFICULTY_BORDER_COLORS[diff]
	var gradient: GradientTexture2D = [v_rank_easy, v_rank_hard, v_rank_vex][diff]
	_set_song_selection_colors(border_color, gradient)
	(difficultyRect.material as ShaderMaterial).set_shader_parameter(&"neon_color", border_color)
	(startButton.material as ShaderMaterial).set_shader_parameter(&"neon_color", border_color)
	_start_ready_glow.modulate = border_color


func _set_song_selection_colors(color: Color, gradient: GradientTexture2D) -> void:
	for connector_name in ["SongConnector1", "SongConnector2", "SongConnector3", "SongConnector4"]:
		TextureBorderHelper.set_border_color(songSelectionHolder.get_node(connector_name), color)

	for holder in _song_holders:
		holder.set_difficulty_style(color, gradient, v_rank_pipe_shading,
				v_rank_pulse_period, v_rank_pulse_strength)

func _refresh_song_data():
	var meta = _get_metadata(0)
	var chart_dir = CHARTS_DIR + "/" + meta.name
	songDataHolder.load_play_data(chart_dir)

func _refresh_all():
	_refresh_difficulty()
	_refresh_holders()
	_refresh_song_data()
	_refresh_can_start()
	settingHolder.refresh()

func _count_notes(chart_path: String) -> int:
	var file = FileAccess.open(chart_path, FileAccess.READ)
	if file == null:
		return 0
	var single = 0
	var long = 0
	var in_lane = false
	while not file.eof_reached():
		var line = file.get_line().strip_edges()
		if line.is_empty() or line.begins_with("#"):
			continue
		var parts = line.split(" ")
		if parts[0] == "LANE":
			in_lane = true
		elif parts[0] == "END":
			in_lane = false
		elif not in_lane and parts.size() >= 5 and not parts[0] in Trigger.TYPE_STRING:
			if int(parts[2]) == 0:
				single += 1
			else:
				long += 1
	return single + 2 * long

func _on_move_left():
	_slide_and_refresh(1)

func _on_move_right():
	_slide_and_refresh(-1)

func _slide_and_refresh(slide_dir: int):
	if setting_open:
		return
	if is_animating:
		_force_finish_slide()
	is_animating = true
	slide_dir_pending = slide_dir
	slide_origin_x = songSelectionHolder.position.x
	var slot_width = get_viewport().get_visible_rect().size.x * 0.45
	slide_tween = create_tween()
	slide_tween.tween_property(songSelectionHolder, "position:x", slide_origin_x + slide_dir * slot_width, 0.3)
	slide_tween.tween_callback(_on_slide_finished)

func _force_finish_slide():
	if slide_tween and slide_tween.is_valid():
		slide_tween.kill()
	_on_slide_finished()

func _on_slide_finished():
	current_index = (current_index - slide_dir_pending + song_list.size()) % song_list.size()
	_refresh_holders()
	_refresh_song_data()
	_refresh_can_start()
	songSelectionHolder.position.x = slide_origin_x
	is_animating = false
	_play_current_song_music()

func _play_current_song_music() -> void:
	var meta = _get_metadata(0)
	var chart_dir = CHARTS_DIR + "/" + meta.name
	var music_path = chart_dir + "/" + meta.music_path
	if not FileAccess.file_exists(music_path):
		musicPlayer.stop()
		return
	var stream := AudioStreamMP3.new()
	stream.data = FileAccess.get_file_as_bytes(music_path)
	stream.loop = true
	musicPlayer.stream = stream
	musicPlayer.play()

func _refresh_can_start():
	if (_can_start()):
		can_start = true
		startButton.modulate = Color(1,1,1)
	else:
		can_start = false
		startButton.modulate = Color(1,1,1,0.1)
	_sync_start_ready_effects()


func _is_start_ready() -> bool:
	return can_start and not setting_open and not is_leaving and newbie_warning == NewbieWarning.None


func _sync_start_ready_effects() -> void:
	var ready_to_start := _is_start_ready()
	startButton.set_instance_shader_parameter(&"active_amount", 1.0 if ready_to_start else 0.0)
	if _start_ready_glow.visible == ready_to_start:
		return
	_start_ready_glow.visible = ready_to_start
	if ready_to_start:
		_start_ready_animation.play(&"shimmer")
	else:
		_start_ready_animation.stop()


func _on_change_difficulty():
	if not setting_open:
		PlayerManager.gameplay.change_difficulty()
		PlayerManager.save_part(&"settings")
		_refresh_all()

func _on_game_start():
	if setting_open:
		close_setting()
		return
	if not _is_start_ready():
		return
	# 초보자 모드의 컷씬이 열리는 시점에 현재 선택곡을 확정한다.
	if PlayerManager.gameplay.newbie_mode and is_animating:
		_force_finish_slide()
		if not _is_start_ready():
			return
	if PlayerManager.gameplay.newbie_mode and PlayerManager.gameplay.selected_difficulty == 2:
		_show_newbie_warning(NewbieWarning.Vex, NEWBIE_VEX_STORY)
	elif GameSession.is_newbie_mode_active() and PlayerManager.gameplay.track_skip != GameEnums.TRACK_SKIP.Off:
		_show_newbie_warning(NewbieWarning.TrackSkip, NEWBIE_TRACK_SKIP_STORY)
	else:
		_start_selected_chart()


func _show_newbie_warning(warning: NewbieWarning, path: String) -> void:
	newbie_warning = warning
	_sync_start_ready_effects()
	# 선택지를 반드시 처리하도록 Esc 건너뛰기는 비활성화한다.
	newbie_story.start_story(path, false)


func _on_newbie_warning_cancel() -> void:
	if newbie_warning == NewbieWarning.None:
		return
	newbie_warning = NewbieWarning.None
	newbie_story.visible = false
	_sync_start_ready_effects()


func _on_newbie_warning_confirm() -> void:
	if newbie_warning == NewbieWarning.None:
		return
	if newbie_warning == NewbieWarning.Vex:
		PlayerManager.gameplay.newbie_mode = false
		PlayerManager.save_part(&"settings")
	# 트랙 스킵은 실제 플레이에서만 무시하고 설정값을 변경하지 않는다.
	newbie_warning = NewbieWarning.None
	newbie_story.visible = false
	_start_selected_chart()


func _start_selected_chart() -> void:
	if is_leaving:
		return
	is_leaving = true
	_sync_start_ready_effects()
	var meta = _get_metadata(0)
	GameSession.selected_chart_dir = CHARTS_DIR + "/" + meta.name
	await TransitionOverlay.close()
	get_tree().change_scene_to_file("res://Scenes/RhythmScene.tscn")


func _can_start() -> bool:
	var meta = _get_metadata(0)
	var chart_dir = CHARTS_DIR + "/" + meta.name
	var diff_name = GameConstants.DIFFICULTY_NAMES[PlayerManager.gameplay.selected_difficulty]
	var chart_path = chart_dir + "/" + diff_name + ".txt"
	var music_path = chart_dir + "/" + meta.music_path
	if not FileAccess.file_exists(chart_path):
		return false
	if not FileAccess.file_exists(music_path):
		return false
	if _count_notes(chart_path) == 0:
		return false
	return true

func _on_enter_setting():
	if setting_open:
		return
	settingPanel._initialize()
	settingPanel.visible = true
	setting_open = true
	_sync_start_ready_effects()

func close_setting():
	settingPanel.visible = false
	PlayerManager.save_part(&"settings")
	setting_open = false
	_sync_start_ready_effects()
	settingHolder.refresh()

func _on_return_to_main():
	if setting_open:
		close_setting()
	elif not is_leaving:
		is_leaving = true
		_sync_start_ready_effects()
		await TransitionOverlay.close()
		get_tree().change_scene_to_file("res://Scenes/MainMenu.tscn")
