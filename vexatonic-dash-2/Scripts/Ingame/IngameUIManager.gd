extends Node

@export var JUDGEMENT_TEXT: PackedScene
@export var score_panel: PanelContainer
@export var score_text: Label
@export var v_score_text: VScoreDisplay
@export var canvasLayer: CanvasLayer
@export var lampTextHolder: Control
@export var resultPanelHolder: Control
@export var rightCover: TextureRect
@export var leftCover: TextureRect
@export var centerCover: TextureRect
@export var forced_stop_section: PanelContainer
@export var forcedStopPanel: Control
@export var forcedStopScorePanel: Control
@export var ingameDataManager: IngameDataManager

@onready var forcedStopInfo: Label = forcedStopPanel.get_node("ForcedStopInfo")
@onready var forcedStopScoreInfo: Label = forcedStopScorePanel.get_node("ForcedStopInfo")

@onready var game_over_text: Label = lampTextHolder.get_node("GameOverText")
@onready var game_finished_text: Label = lampTextHolder.get_node("GameFinishedText")
@onready var full_combo_text: Label = lampTextHolder.get_node("FullComboText")
@onready var full_vexatonic: Control = lampTextHolder.get_node("FullVexatonic")
@onready var full_text: Label = full_vexatonic.get_node("FullText")
@onready var beam_source: TextureRect = full_vexatonic.get_node("BeamSource")
@onready var slash: PolygonControl = full_vexatonic.get_node("Slash")
@onready var side_glow: NinePatchRect = slash.get_node("SideGlow")
@onready var vexatonic_text: Label = full_vexatonic.get_node("VexatonicText")
@onready var vexatonic_flash: TextureRect = lampTextHolder.get_node("VexatonicFlash")
@onready var perfect_paint_text: Label = lampTextHolder.get_node("PerfectPaintText")

@onready var resultPanel = resultPanelHolder.get_node("ResultPanel")
@onready var scoreText = resultPanelHolder.get_node("ResultPanel/VariableLabelHolder/ScoreText")
@onready var paintText = resultPanelHolder.get_node("ResultPanel/VariableLabelHolder/PaintText")
@onready var vexatonicText: RichTextLabel = resultPanelHolder.get_node("ResultPanel/VariableLabelHolder/VexatonicText")
@onready var sparklicText: RichTextLabel = resultPanelHolder.get_node("ResultPanel/VariableLabelHolder/SparklicText")
@onready var wildText: RichTextLabel = resultPanelHolder.get_node("ResultPanel/VariableLabelHolder/WildText")
@onready var missText: RichTextLabel = resultPanelHolder.get_node("ResultPanel/VariableLabelHolder/MissText")
@onready var fastLabel: Label = resultPanel.get_node("ConstantLabelHolder/FastLabel")
@onready var lateLabel: Label = resultPanel.get_node("ConstantLabelHolder/LateLabel")
@onready var resultVScoreLabel: Label = resultPanel.get_node("ConstantLabelHolder/VScoreLabel")
@onready var resultVScoreText: VScoreDisplay = resultPanel.get_node("VariableLabelHolder/VScoreText")
@onready var fastText: Label = resultPanelHolder.get_node("ResultPanel/VariableLabelHolder/FastText")
@onready var lateText: Label = resultPanelHolder.get_node("ResultPanel/VariableLabelHolder/LateText")
@onready var rankText = resultPanelHolder.get_node("ResultPanel/VariableLabelHolder/RankText")
@onready var comboLampText = resultPanelHolder.get_node("ResultPanel/VariableLabelHolder/ComboLampText")
@onready var paintLampText = resultPanelHolder.get_node("ResultPanel/VariableLabelHolder/PaintLampText")


func setup():
	canvasLayer.get_node("Control/TrackInfo").setup(get_parent().levelData.metadata, GameSession.difficulty)
	resultVScoreLabel.add_theme_color_override(&"font_color", VScoreDisplay.SCORE_COLOR)
	set_cover()
	_refresh_v_score()

	match PlayerManager.display.score_display:
		GameEnums.SCORE_DISPLAY.Increasing:
			score_text.text = "0000000"
		GameEnums.SCORE_DISPLAY.Decreasing:
			score_text.text = "%07d" % ingameDataManager.get_max_score()

	var track_skip_active = ingameDataManager.get_effective_track_skip() != GameEnums.TRACK_SKIP.Off
	forcedStopPanel.visible = track_skip_active
	if track_skip_active:
		forcedStopInfo.text = _forced_stop_text()

	var score_based = track_skip_active and ingameDataManager.margin_applicable
	forcedStopScorePanel.visible = score_based
	if score_based:
		forcedStopScoreInfo.text = "앞으로 %d" % (ingameDataManager.get_max_score() - ingameDataManager.track_skip_border)

	forced_stop_section.visible = track_skip_active
	score_panel.reset_size.call_deferred()
	refresh_UI()

func _forced_stop_text() -> String:
	match ingameDataManager.get_effective_track_skip():
		GameEnums.TRACK_SKIP.FVPP: return "FVPP 실패 시 강제종료"
		GameEnums.TRACK_SKIP.FV: return "FV 실패 시 강제종료"
		GameEnums.TRACK_SKIP.FC: return "FC 실패 시 강제종료"
		GameEnums.TRACK_SKIP.SSS: return "SSS 미만 시 강제종료"
		GameEnums.TRACK_SKIP.SS: return "SS 미만 시 강제종료"
		GameEnums.TRACK_SKIP.S: return "S 미만 시 강제종료"
		GameEnums.TRACK_SKIP.BestScore: return "최고기록 미만 시 강제종료"
	return ""

func refresh_UI():
	resultPanelHolder.visible = false
	_hide_lamps()
	for label in [fastLabel, lateLabel, resultVScoreLabel]:
		label.modulate.a = 0.0
	for label in resultPanelHolder.get_node("ResultPanel/VariableLabelHolder").get_children():
		label.modulate.a = 0.0


func _hide_lamps() -> void:
	for lamp in [game_over_text, game_finished_text, full_combo_text, full_vexatonic, perfect_paint_text]:
		lamp.hide()


func _refresh_v_score() -> void:
	if PlayerManager.display.score_display == GameEnums.SCORE_DISPLAY.Decreasing:
		v_score_text.set_score(ingameDataManager.get_possible_v_score())
	else:
		v_score_text.set_score(ingameDataManager.v_score)


func _on_status_update(status: GameStatus) -> void:
	# 스코어 표시
	var rounded
	match PlayerManager.display.score_display:
		GameEnums.SCORE_DISPLAY.Increasing:
			rounded = roundi(status.score)
		GameEnums.SCORE_DISPLAY.Decreasing:
			rounded = roundi(status.possible_score)
	score_text.text = "%07d" % rounded
	_refresh_v_score()
	
	var note_position := get_judgement_text_pos(status.note)

	# 판정 텍스트 표시
	var judgement_text = JUDGEMENT_TEXT.instantiate()
	canvasLayer.add_child(judgement_text)
	judgement_text.global_position = note_position
	judgement_text.show_text(status.judgement, status.combo, status.fastslow, status.combo_cut)
	
	var tween = judgement_text.create_tween()
	tween.tween_property(judgement_text, "position:y", judgement_text.position.y - 100, 0.6)
	tween.parallel().tween_property(judgement_text, "modulate:a", 0.0, 0.6)
	tween.tween_callback(judgement_text.queue_free)

	# 강제종료 기준 스코어 표시 (랭크/최고기록 기준일 때만)
	if status.track_skip_margin_applicable:
		forcedStopScoreInfo.text = "앞으로 %d" % max(0, status.track_skip_margin)


const COUNT_PADDING_COLOR := Color(1, 1, 1, 0.4)
const RANK_NAMES = ["", "D", "C", "B", "A", "AA", "AAA", "S", "SS", "SSS", "V"]

func _fit_resting_slash() -> void:
	const HEIGHT_RATIO := 0.9
	var height := lampTextHolder.size.y
	var top := height * (1.0 - HEIGHT_RATIO) * 0.5 - full_vexatonic.position.y
	var ratio := height * HEIGHT_RATIO / slash.size.y
	# 기존 사선의 기울기와 경로를 유지하면서 위아래에 5%씩 남긴다.
	var slope := slash.size.x / slash.size.y
	var right := slash.position.x + slash.size.x + (slash.position.y - top) * slope
	slash.size *= ratio
	slash.position = Vector2(right - slash.size.x, top)

	# 중앙 두 꼭짓점의 실제 간격과 발사 시 후광 폭은 그대로 유지한다.
	var points := slash.points.duplicate()
	for i in [1, 3]:
		points[i].x = 0.5 + (points[i].x - 0.5) / ratio
	slash.points = points
	side_glow.size.x *= ratio


func _animate_full_vexatonic(tween: Tween) -> void:
	const FLY_TIME := 0.3
	const MARGIN := 32.0
	_fit_resting_slash()
	var full_x := full_text.position.x
	var vexatonic_x := vexatonic_text.position.x
	var slash_position := slash.position
	var core_color := slash.color
	var border_color := slash.border_color

	# 램프 영역은 화면 전체를 채운다. 그림자까지 화면 밖에서 출발시킨다.
	var screen_left := -full_vexatonic.position.x
	full_text.position.x = screen_left - full_text.size.x - MARGIN
	vexatonic_text.position.x = screen_left + lampTextHolder.size.x + MARGIN

	# 사선을 연장한 선과 화면 상단이 만나는 지점에 광원을 고정한다.
	var direction := Vector2(-slash.size.x, slash.size.y)
	var top_distance := full_vexatonic.position.y + slash_position.y
	var beam_scale := (lampTextHolder.size.y + MARGIN) / slash.size.y
	slash.pivot_offset = Vector2(slash.size.x, 0.0)
	slash.position -= direction * (top_distance / slash.size.y)
	beam_source.position = slash.position + slash.pivot_offset - beam_source.size * 0.5
	beam_source.modulate.a = 0.0

	# 후광의 양 끝은 둥글게 유지하고, 가운데만 사선 길이만큼 늘린다.
	side_glow.size.y = direction.length() + side_glow.patch_margin_top + side_glow.patch_margin_bottom
	side_glow.pivot_offset = side_glow.size * 0.5
	side_glow.position = slash.size * 0.5 - side_glow.pivot_offset
	side_glow.rotation = Vector2.DOWN.angle_to(direction)
	side_glow.modulate.a = 1.0
	slash.hide()
	slash.scale = Vector2.ZERO
	slash.color = Color(2.0, 2.0, 2.0)
	slash.border_color = Color(1.5, 0.75, 1.25)
	full_vexatonic.show()

	tween.tween_property(beam_source, "modulate:a", 1.0, 0.7)
	tween.tween_callback(slash.show)
	tween.tween_property(slash, "scale", Vector2.ONE * beam_scale, 0.1)
	tween.parallel().tween_property(full_text, "position:x", full_x, FLY_TIME) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_interval(0.4)

	# 빛이 양끝에서 줄어드는 동안 VEXATONIC도 동시에 제자리로 들어온다.
	tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(vexatonic_text, "position:x", vexatonic_x, FLY_TIME)
	tween.parallel().tween_callback(_flash_full_vexatonic)
	tween.parallel().tween_property(beam_source, "modulate:a", 0.0, FLY_TIME)
	tween.parallel().tween_property(side_glow, "modulate:a", 0.0, FLY_TIME)
	tween.parallel().tween_property(slash, "position", slash_position, FLY_TIME)
	tween.parallel().tween_property(slash, "scale", Vector2.ONE, FLY_TIME)
	tween.parallel().tween_property(slash, "color", core_color, FLY_TIME)
	tween.parallel().tween_property(slash, "border_color", border_color, FLY_TIME)
	tween.set_trans(Tween.TRANS_LINEAR)


func _flash_full_vexatonic() -> void:
	# Perfect Paint와 결과 패널의 등장 시간을 유지하면서 잔광만 3초간 남긴다.
	vexatonic_flash.modulate.a = 1.0
	vexatonic_flash.show()
	var flash_tween := vexatonic_flash.create_tween()
	flash_tween.tween_property(vexatonic_flash, "modulate:a", 0.2, 3.0) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	flash_tween.tween_callback(vexatonic_flash.hide)


func _play_lamp_animation(lamp: GameEnums.ComboLamp, perfect_paint: bool) -> void:
	var tween := create_tween()
	match lamp:
		GameEnums.ComboLamp.GameOver:
			game_over_text.show()
		GameEnums.ComboLamp.None:
			game_finished_text.show()
		GameEnums.ComboLamp.FullCombo:
			full_combo_text.show()
		GameEnums.ComboLamp.FullVexatonic:
			_animate_full_vexatonic(tween)

	var paint_y := perfect_paint_text.position.y
	if perfect_paint:
		if lamp == GameEnums.ComboLamp.FullVexatonic:
			# 두 줄로 구성된 램프 아래에 배치한다.
			perfect_paint_text.position.y = full_vexatonic.position.y + full_vexatonic.size.y
		else:
			tween.tween_interval(0.7)
		perfect_paint_text.modulate.a = 0.0
		perfect_paint_text.show()
		tween.tween_property(perfect_paint_text, "modulate:a", 1.0, 1.0)

	tween.tween_interval(2.0)
	await tween.finished
	_hide_lamps()
	perfect_paint_text.position.y = paint_y


func show_result_2(data: Dictionary) -> void:
	var lamp: GameEnums.ComboLamp = data["combo_lamp"]
	await _play_lamp_animation(lamp, data["perfect_paint"])

	var tween := create_tween()
	# 텍스트 값 설정 (modulate.a = 0 상태이므로 보이지 않음)
	scoreText.text = "%07d" % data["score"]
	rankText.text = RANK_NAMES[data["rank"]]
	var paint_pct: String
	if data["perfect_paint"]:
		paint_pct = "100.0%"
	else:
		paint_pct = "%.1f%%" % (floor(data["paint_ratio"] * 1000.0) / 10.0)
	paintText.text = "Paint  %s" % paint_pct
	vexatonicText.text = VScoreDisplay.format_digits(data["vexatonic"], COUNT_PADDING_COLOR)
	sparklicText.text = VScoreDisplay.format_digits(data["sparklic"], COUNT_PADDING_COLOR)
	wildText.text = VScoreDisplay.format_digits(data["wild"], COUNT_PADDING_COLOR)
	missText.text = VScoreDisplay.format_digits(data["miss"], COUNT_PADDING_COLOR)
	fastText.text = "%04d" % data["fast"]
	lateText.text = "%04d" % data["slow"]
	resultVScoreText.set_score(data["v_score"])
	if lamp == GameEnums.ComboLamp.FullVexatonic:
		comboLampText.text = "FULL VEXATONIC"
	elif lamp == GameEnums.ComboLamp.FullCombo:
		comboLampText.text = "FULL COMBO"

	  # resultPanel을 화면 오른쪽 밖으로 초기 배치
	var vp_width = get_viewport().get_visible_rect().size.x
	var orig_panel_x = resultPanel.position.x
	resultPanel.position.x = orig_panel_x + vp_width

	resultPanelHolder.show()

	  # 1. ResultPanel - 효과A: 오른쪽에서 날아옴
	tween.tween_property(resultPanel, "position:x", orig_panel_x, 1.0) \
		.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)

	  # 2. scoreText - 효과B: 크게 시작해서 줄어듦
	tween.tween_callback(func(): scoreText.pivot_offset = scoreText.size / 2)
	tween.tween_property(scoreText, "scale", Vector2.ONE, 1.0).from(Vector2(2.0, 2.0)) \
		.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.parallel().tween_property(scoreText, "modulate:a", 1.0, 1.0).from(0.0)

	  # 3. rankLabel - 효과B
	tween.tween_callback(func(): rankText.pivot_offset = rankText.size / 2)
	tween.tween_property(rankText, "scale", Vector2.ONE, 1.0).from(Vector2(2.0, 2.0)) \
		.set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	tween.parallel().tween_property(rankText, "modulate:a", 1.0, 1.0).from(0.0)

	# 4. 같은 행의 제목과 수치는 함께 나타난다.
	var rows := [
		[paintText], [vexatonicText], [sparklicText], [wildText], [missText],
		[fastLabel, fastText, lateLabel, lateText],
		[resultVScoreLabel, resultVScoreText],
	]
	var stats := create_tween().set_parallel()
	for i in rows.size():
		var delay := i * 0.25
		for node: Control in rows[i]:
			stats.tween_property(node, "position:y", node.position.y, 0.3) \
				.from(node.position.y + 30.0).set_delay(delay) \
				.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
			stats.tween_property(node, "modulate:a", 1.0, 0.3).from(0.0).set_delay(delay)
	tween.tween_subtween(stats)

	  # 5. comboLampText - 효과B (full combo 또는 full vexatonic일 때만)
	if lamp >= GameEnums.ComboLamp.FullCombo:
		tween.tween_callback(func(): comboLampText.pivot_offset = comboLampText.size / 2)
		tween.tween_property(comboLampText, "scale", Vector2.ONE, 1.0).from(Vector2(2.0, 2.0)) \
		  .set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		tween.parallel().tween_property(comboLampText, "modulate:a", 1.0, 1.0).from(0.0)

	  # 6. paintLampText - 효과B (perfect paint일 때만)
	if data["perfect_paint"]:
		tween.tween_callback(func(): paintLampText.pivot_offset = paintLampText.size / 2)
		tween.tween_property(paintLampText, "scale", Vector2.ONE, 1.0).from(Vector2(2.0, 2.0)) \
		  .set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		tween.parallel().tween_property(paintLampText, "modulate:a", 1.0, 1.0).from(0.0)

	tween.tween_callback(func(): InputManager.pressed_enter.connect(_on_result_confirm, CONNECT_ONE_SHOT))
	
func _on_result_confirm():
	await TransitionOverlay.close()
	get_tree().change_scene_to_file("res://Scenes/SelectSong.tscn")

func get_judgement_text_pos(note: Note) -> Vector2:
	var note_pos = get_viewport().get_canvas_transform() * note.global_position
	if (GameSession.gamemode == GameEnums.GAMEMODE.Suregi):
		note_pos.y = get_viewport().get_visible_rect().size.y * 0.65
	else:
		note_pos.x = get_viewport().get_visible_rect().size.x * 0.2
	return note_pos  # 마지막 canvas_transform 제거

func set_cover():
	if (GameSession.gamemode == GameEnums.GAMEMODE.Suregi):
		leftCover.visible = true
		rightCover.visible = true
		var ratio2 = PlayerManager.display.cover2 * 0.05
		centerCover.visible = ratio2 > 0.0
		centerCover.anchor_bottom = ratio2
	else:
		leftCover.visible = false
		centerCover.visible = false
		var ratio1 = PlayerManager.display.cover1 * 0.06
		rightCover.visible = ratio1 > 0.0
		rightCover.anchor_left = 1.0 - ratio1
