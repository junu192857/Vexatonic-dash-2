extends Node
class_name IngameDataManager

const MAX_NOTE_SCORE = 990000.0
const MAX_LONG_BONUS = 10000.0
const NEWBIE_SCORE_MULTIPLIER = 0.9

enum RankBorder { D = 0, C = 500000, B = 750000, A = 850000, AA = 900000, AAA = 950000, S = 975000, SS = 990000, SSS = 995000, V = 1000000 }

var run_player: PlayerData
var run_difficulty: int
var newbie_active: bool = false
var score: float = 0
var v_score: int = 0
var score_per_note: float = 0
var combo: int
var total_long_length: float
var total_long_length_current: float
var pressed_long_length: float = 0.0
var pressed_note_count: int = 0
var total_note_calls: int = 0
var vexatonic_count: int = 0
var sparklic_count: int = 0
var wild_count: int = 0
var miss_count: int = 0
var fast_count: int = 0
var slow_count: int = 0
var track_skip_border: int = 0
var margin_applicable: bool = false
var _combo_lamp: GameEnums.ComboLamp = GameEnums.ComboLamp.FullVexatonic
var best_score_border: int = 0
# 일시정지를 한 번이라도 사용했으면 true - on_song_end()에서 기록 저장을 막는 용도
var record_disabled: bool = false

signal status_updated(status: GameStatus)
signal all_notes_cleared
signal game_over_triggered

func catch_judgement(judgement: int, note: Note, is_long_end: bool, fastslow: Note.Fastslow):
	match judgement:
		0: #Vexatonic
			score += score_per_note
			combo += 1
			vexatonic_count += 1
		1: #Sparklic
			score += 0.9 * score_per_note
			combo += 1
			sparklic_count += 1
			if _combo_lamp == GameEnums.ComboLamp.FullVexatonic:
				_combo_lamp = GameEnums.ComboLamp.FullCombo
		2: #Wild
			score += 0.5 * score_per_note
			combo = 0
			wild_count += 1
			_combo_lamp = GameEnums.ComboLamp.None
		3: #miss
			combo = 0
			miss_count += 1
			_combo_lamp = GameEnums.ComboLamp.None
		_:
			push_error("Invalid judgement")
			return
	
	# V-Score는 일반 점수 배율과 무관하며, 음수여도 다음 판정까지 그대로 누적한다.
	if judgement == Note.Judgement.VEXATONIC:
		if fastslow == Note.Fastslow.NOTHING:
			v_score += 1
	else:
		v_score -= 2

	# Count timing offsets before notifying the UI or ending the song.
	if judgement != Note.Judgement.MISS:
		match fastslow:
			Note.Fastslow.FAST:
				fast_count += 1
			Note.Fastslow.SLOW:
				slow_count += 1

	pressed_note_count += 1
	
	if (is_long_end):
		pressed_long_length += note.get_parent().total_pressed_time
	# 초보자 모드의 감소 점수에서는 종료된 롱노트만 계산에 반영한다.
	# 시작/끝 중복 차감 또는 점프 지속시간 때문에 감소 점수가 틀어지지 않도록 한다.
	if not newbie_active or is_long_end:
		total_long_length_current += note.get_data().end_time - note.get_data().time
	
	var current_score = (score + calculate_longNote_score(pressed_long_length)) * _score_multiplier()
	var possible_score = get_possible_max(score, pressed_long_length)
	var margin = roundi(possible_score) - track_skip_border if margin_applicable else 0
	var status = GameStatus.new(judgement, current_score, possible_score, combo, note, fastslow, _combo_lamp == GameEnums.ComboLamp.None, margin_applicable, margin)
	status_updated.emit(status)

	if _combo_lamp != GameEnums.ComboLamp.GameOver and _check_track_skip(possible_score):
		_combo_lamp = GameEnums.ComboLamp.GameOver
		game_over_triggered.emit()
		return

	if total_note_calls > 0 and pressed_note_count >= total_note_calls:
		all_notes_cleared.emit()



func get_effective_track_skip() -> GameEnums.TRACK_SKIP:
	return GameEnums.TRACK_SKIP.Off if newbie_active else PlayerManager.gameplay.track_skip


# 플레이 도중 계정이 바뀌어도 다른 플레이어에게 기록이 저장되지 않도록 한다.
func _setup_track_skip(path: String) -> void:
	run_player = PlayerManager.data
	run_difficulty = GameSession.difficulty
	best_score_border = 0
	if get_effective_track_skip() == GameEnums.TRACK_SKIP.BestScore:
		var record := run_player.records.find(path, run_difficulty)
		if record != null:
			best_score_border = record.best_score
	track_skip_border = _track_skip_border()
	margin_applicable = _is_score_based_track_skip()

func _is_score_based_track_skip() -> bool:
	return get_effective_track_skip() in [GameEnums.TRACK_SKIP.SSS, GameEnums.TRACK_SKIP.SS, GameEnums.TRACK_SKIP.S, GameEnums.TRACK_SKIP.BestScore]

func _track_skip_border() -> int:
	match get_effective_track_skip():
		GameEnums.TRACK_SKIP.SSS: return RankBorder.SSS
		GameEnums.TRACK_SKIP.SS: return RankBorder.SS
		GameEnums.TRACK_SKIP.S: return RankBorder.S
		GameEnums.TRACK_SKIP.BestScore: return best_score_border
	return 0

# 현재 상태로 트랙 스킵 조건에 해당하는지 체크. FVPP/FV/FC는 콤보 램프 기준, 나머지는 possible_score 기준
func _check_track_skip(possible_score: float) -> bool:
	match get_effective_track_skip():
		GameEnums.TRACK_SKIP.Off:
			return false
		GameEnums.TRACK_SKIP.FVPP:
			# Full Vexatonic이 깨졌거나, 지금부터 남은 롱노트를 전부 완벽히 잡아도 Perfect Paint(10000) 달성이 불가능한 경우
			if _combo_lamp != GameEnums.ComboLamp.FullVexatonic:
				return true
			var best_possible_pressed = pressed_long_length + (total_long_length - total_long_length_current)
			return roundi(calculate_longNote_score(best_possible_pressed)) != 10000
		GameEnums.TRACK_SKIP.FV:
			return _combo_lamp != GameEnums.ComboLamp.FullVexatonic
		GameEnums.TRACK_SKIP.FC:
			return _combo_lamp == GameEnums.ComboLamp.None
		GameEnums.TRACK_SKIP.SSS, GameEnums.TRACK_SKIP.SS, GameEnums.TRACK_SKIP.S, GameEnums.TRACK_SKIP.BestScore:
			return roundi(possible_score) < _track_skip_border()
	return false

func set_total_notes(noteDatas: Array[NoteData], p_newbie_active: bool = false):
	newbie_active = p_newbie_active
	var single_count = noteDatas.filter(func(n): return n.type != 1).size()
	var long_notes = noteDatas.filter(func(n): return n.type == 1)
	var long_count = long_notes.size()
	total_long_length = long_notes.reduce(func(acc, n): return acc + n.end_time - n.time, 0.0)
	if (single_count + long_count != noteDatas.size()):
		push_error("Note count do not match")
	
	total_note_calls = single_count + 2 * long_count
	score_per_note = (MAX_NOTE_SCORE + MAX_LONG_BONUS) / total_note_calls if long_count == 0 else MAX_NOTE_SCORE / total_note_calls
	
func _score_multiplier() -> float:
	return NEWBIE_SCORE_MULTIPLIER if newbie_active else 1.0


func get_max_score() -> int:
	return roundi((MAX_NOTE_SCORE + MAX_LONG_BONUS) * _score_multiplier())


func get_possible_v_score() -> int:
	# 남은 판정을 모두 Critical로 처리했을 때의 최종 V-Score.
	return v_score + (total_note_calls - pressed_note_count)


func get_possible_max(note_score: float, pressed: float):
	return (note_score + score_per_note * (total_note_calls - pressed_note_count) + \
		   calculate_longNote_score(total_long_length - total_long_length_current + pressed)) * _score_multiplier()


func get_final_score() -> int:
	return roundi((score + calculate_longNote_score(pressed_long_length)) * _score_multiplier())

func calculate_longNote_score(pressed: float):
	if (total_long_length == 0): return 0
	var ratio = pressed / total_long_length
	if (ratio < 0.9):
		return ratio * 0.5 * MAX_LONG_BONUS
	else:
		return 0.45 * MAX_LONG_BONUS + (ratio - 0.9) * 5.5 * MAX_LONG_BONUS
	
func _get_rank(final_score_int: int) -> GameEnums.Rank:
	if final_score_int >= RankBorder.V:	return GameEnums.Rank.V
	if final_score_int >= RankBorder.SSS:	return GameEnums.Rank.SSS
	if final_score_int >= RankBorder.SS:	return GameEnums.Rank.SS
	if final_score_int >= RankBorder.S:	return GameEnums.Rank.S
	if final_score_int >= RankBorder.AAA:	return GameEnums.Rank.AAA
	if final_score_int >= RankBorder.AA:	return GameEnums.Rank.AA
	if final_score_int >= RankBorder.A:	return GameEnums.Rank.A
	if final_score_int >= RankBorder.B:	return GameEnums.Rank.B
	if final_score_int >= RankBorder.C:	return GameEnums.Rank.C
	return GameEnums.Rank.D

func on_song_end(chart_path: String) -> void:
	# 플레이 중의 음수 누적은 유지하고, 종료 시점에만 최종 점수를 보정한다.
	v_score = maxi(0, v_score)
	if record_disabled or run_player == null or run_player != PlayerManager.data:
		return
	var final_score = get_final_score()
	var paint = roundi(calculate_longNote_score(pressed_long_length)) == 10000
	var paint_ratio = pressed_long_length / total_long_length if total_long_length > 0 else 1.0
	var rank = _get_rank(final_score)

	var records := run_player.records
	var previous := records.find(chart_path, run_difficulty)
	var old_score := previous.best_score if previous != null else 0
	if newbie_active and final_score <= old_score:
		return

	var record := records.ensure(chart_path, run_difficulty)
	record.update_score(final_score)
	if not newbie_active:
		record.update_normal(v_score, vexatonic_count, int(_combo_lamp), paint, int(rank), paint_ratio)
	PlayerManager.save_part(&"records")

func get_result_data() -> Dictionary:
	var final_score = get_final_score()
	var paint_ratio = pressed_long_length / total_long_length if total_long_length > 0 else 1.0
	return {
		"score": final_score,
		"v_score": v_score,
		"vexatonic": vexatonic_count,
		"sparklic": sparklic_count,
		"wild": wild_count,
		"miss": miss_count,
		"fast": fast_count,
		"slow": slow_count,
		"paint_ratio": paint_ratio,
		"perfect_paint": roundi(calculate_longNote_score(pressed_long_length)) == 10000,
		"combo_lamp": _combo_lamp,
		"rank": _get_rank(final_score),
	}
