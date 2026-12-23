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
@onready var full_combo: Control = lampTextHolder.get_node("FullCombo")
@onready var full_combo_text: Label = full_combo.get_node("FullComboText")
@onready var full_combo_shadow: Label = full_combo_text.get_node("FullComboShadow")
@onready var full_combo_dots: CPUParticles2D = full_combo.get_node("Dots")
@onready var full_combo_flash: TextureRect = full_combo.get_node("FullComboFlash")
@onready var full_vexatonic: Control = lampTextHolder.get_node("FullVexatonic")
@onready var electric_effect: ElectricEffect = canvasLayer.get_node("Control/ElectricEffect")
@onready var full_text: Label = full_vexatonic.get_node("FullText")
@onready var beam_source: TextureRect = full_vexatonic.get_node("BeamSource")
@onready var slash: PolygonControl = full_vexatonic.get_node("Slash")
@onready var side_glow: NinePatchRect = slash.get_node("SideGlow")
@onready var vexatonic_text: Label = full_vexatonic.get_node("VexatonicText")
@onready var vexatonic_flash: TextureRect = lampTextHolder.get_node("VexatonicFlash")
@onready var perfect_paint_text: Label = lampTextHolder.get_node("PerfectPaintText")
var _beam_pulse: Tween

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
	full_combo_dots.emitting = false
	electric_effect.stop()
	if _beam_pulse:
		_beam_pulse.kill()
		_beam_pulse = null
	for lamp in [game_over_text, game_finished_text, full_combo, full_vexatonic, perfect_paint_text]:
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

func _animate_full_combo(tween: Tween) -> void:
	const DURATION := 4.0
	full_combo.show()
	full_combo.queue_redraw()
	_emit_full_combo_dots()
	electric_effect.play_straight(full_combo_text)
	full_combo_flash.modulate.a = 0.5
	tween.tween_property(full_combo_flash, "modulate:a", 0.1, DURATION) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_flicker_full_combo_shadow(tween, 2.0)


func _flicker_full_combo_shadow(tween: Tween, duration: float) -> void:
	full_combo_shadow.show()
	var rng := RandomNumberGenerator.new()
	var time := rng.randf_range(0.25, 0.5)
	# 짧게 두세 번 깜빡인 뒤에는 잠시 켜 둔다. 마지막에는 항상 켜진 채로 끝낸다.
	while time < duration:
		for i in rng.randi_range(2, 3):
			var on_time := time + rng.randf_range(0.06, 0.14)
			if on_time >= duration:
				return
			tween.parallel().tween_callback(full_combo_shadow.hide).set_delay(time)
			tween.parallel().tween_callback(full_combo_shadow.show).set_delay(on_time)
			time = on_time + rng.randf_range(0.08, 0.18)
		time += rng.randf_range(0.35, 0.7)


func _full_combo_text_size() -> Vector2:
	var font := full_combo_text.get_theme_font("font")
	return font.get_string_size(full_combo_text.text, HORIZONTAL_ALIGNMENT_LEFT, -1, full_combo_text.get_theme_font_size("font_size"))


func _draw_full_combo_glow() -> void:
	# 글자 모양을 따라 넓은 하늘색 후광부터 안쪽의 밝은 테두리까지 겹친다.
	var font := full_combo_text.get_theme_font("font")
	var font_size := full_combo_text.get_theme_font_size("font_size")
	var baseline := full_combo_text.position + (full_combo_text.size - _full_combo_text_size()) * 0.5
	baseline.y += font.get_ascent(font_size)
	for i in range(8, 0, -1):
		var glow := Color(0.05, 0.68, 1.0, 0.016 * (9 - i))
		full_combo.draw_string_outline(font, baseline, full_combo_text.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
			font_size, 8 + i * 6, glow)


func _emit_full_combo_dots() -> void:
	# 글자 둘레에서 바깥쪽을 향해 발산하도록 시작점과 방향을 함께 지정한다.
	var extent := _full_combo_text_size() * Vector2(0.5, 0.35)
	var points := PackedVector2Array()
	var normals := PackedVector2Array()
	for side in [-1.0, 1.0]:
		for i in 80:
			var x := remap(i, 0, 79, -1.0, 1.0)
			points.append(Vector2(x * extent.x, side * extent.y))
			normals.append(Vector2(x * 0.75, side).normalized())
	full_combo_dots.position = full_combo_text.get_rect().get_center()
	full_combo_dots.emission_points = points
	full_combo_dots.emission_normals = normals
	full_combo_dots.restart()


func _fit_slash_to_screen() -> void:
	# 회전한 직사각형의 폭은 고정하고 양 끝의 테두리는 화면 밖에 둔다.
	const OVERSCAN := 16.0
	var direction := Vector2.DOWN.rotated(slash.rotation)
	var pivot := slash.size * slash.pivot_offset_ratio
	var origin := slash.position + pivot
	origin -= direction * ((full_vexatonic.position.y + origin.y) / direction.y)
	beam_source.position = origin - beam_source.size * 0.5

	var length := lampTextHolder.size.y / direction.y + 2.0 * OVERSCAN
	side_glow.size.x *= length / slash.size.y
	slash.size.y = length
	slash.position = origin - pivot - direction * OVERSCAN
	side_glow.size.y = length + side_glow.patch_margin_top + side_glow.patch_margin_bottom
	side_glow.position = (slash.size - side_glow.size) * 0.5


func _animate_full_vexatonic(tween: Tween) -> void:
	const FLY_TIME := 0.3
	const MARGIN := 32.0
	_fit_slash_to_screen()
	var full_x := full_text.position.x
	var vexatonic_x := vexatonic_text.position.x
	var core_color := slash.color
	var border_color := slash.border_color

	# 램프 영역은 화면 전체를 채운다. 그림자까지 화면 밖에서 출발시킨다.
	var screen_left := -full_vexatonic.position.x
	full_text.position.x = screen_left - full_text.size.x - MARGIN
	vexatonic_text.position.x = screen_left + lampTextHolder.size.x + MARGIN

	beam_source.modulate.a = 0.0
	side_glow.modulate.a = 1.0
	slash.hide()
	slash.scale.y = 0.0
	slash.color = Color(2.0, 2.0, 2.0)
	slash.border_color = Color(1.5, 0.75, 1.25)
	full_vexatonic.show()

	tween.tween_property(beam_source, "modulate:a", 1.0, 0.7)
	tween.tween_callback(slash.show)
	tween.tween_property(slash, "scale:y", 1.0, 0.1)
	tween.parallel().tween_property(full_text, "position:x", full_x, FLY_TIME) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_interval(0.2)

	# VEXATONIC이 도착하면 광원 점멸과 전류를 동시에 시작한다.
	tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(vexatonic_text, "position:x", vexatonic_x, FLY_TIME)
	tween.parallel().tween_callback(_flash_full_vexatonic)
	tween.parallel().tween_property(side_glow, "modulate:a", 0.0, FLY_TIME)
	tween.parallel().tween_property(slash, "color", core_color, FLY_TIME)
	tween.parallel().tween_property(slash, "border_color", border_color, FLY_TIME)
	tween.tween_callback(_start_beam_pulse)
	tween.parallel().tween_callback(electric_effect.play.bind(full_text, slash, vexatonic_text))
	tween.set_trans(Tween.TRANS_LINEAR)


func _start_beam_pulse() -> void:
	_beam_pulse = beam_source.create_tween().set_loops()
	_beam_pulse.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_beam_pulse.tween_property(beam_source, "modulate:a", 0.4, 0.5)
	_beam_pulse.tween_property(beam_source, "modulate:a", 1.0, 0.5)


func _flash_full_vexatonic() -> void:
	# Perfect Paint와 결과 패널의 등장 시간을 유지하면서 잔광만 3초간 남긴다.
	vexatonic_flash.modulate.a = 1.0
	vexatonic_flash.show()
	var flash_tween := vexatonic_flash.create_tween()
	flash_tween.tween_property(vexatonic_flash, "modulate:a", 0.2, 4.0) \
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
			_animate_full_combo(tween)
			# 섬광이 끝나기 전에도 Perfect Paint 또는 결과 대기 시간을 시작한다.
			tween.parallel()
		GameEnums.ComboLamp.FullVexatonic:
			_animate_full_vexatonic(tween)

	var paint_y := perfect_paint_text.position.y
	if perfect_paint:
		var delay := 0.7
		if lamp == GameEnums.ComboLamp.FullVexatonic:
			perfect_paint_text.position.y = full_vexatonic.position.y + full_vexatonic.size.y
			delay = 0.0
		elif lamp == GameEnums.ComboLamp.FullCombo:
			perfect_paint_text.position.y = full_combo_shadow.get_global_rect().end.y - lampTextHolder.global_position.y
		perfect_paint_text.modulate.a = 0.0
		perfect_paint_text.show()
		tween.tween_property(perfect_paint_text, "modulate:a", 1.0, 1.0).set_delay(delay)

	tween.tween_interval(4.0)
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
