extends Node2D
class_name Note


const CRITICAL_MS = 17
const VEXATONIC_MS = 42
const SPARKLIC_MS = 84
const WILD_MS = 126

enum Judgement { VEXATONIC = 0, SPARKLIC = 1, WILD = 2, MISS = 3, PASS = 4 }
enum Fastslow { NOTHING = 0, FAST = 1, SLOW = 2 }
signal judgement_spread(judgement: int, note: Note, is_long_end: bool, fastslow: Fastslow)

@onready var body:Sprite2D = $NoteBody2
@onready var line:Line2D = $NoteLine

var data: NoteData

var is_hit := false
var is_marker
var end_judged := false

#=============== NoteData 값 가져오기 =======================

func set_data(p_data: NoteData):
	if (is_marker):
		get_parent().data = p_data
	else:
		data = p_data

func select_color():
	if (get_data().type == 2 and is_marker):
		body.modulate = Color(1,1,1)
	else:
		body.modulate = GameColors.UNPROCESSED_COLORS[get_data().color]

func process_input(p_color: int, pressed_ms: float) -> int:
	if is_hit: return Judgement.PASS
	if get_data().color != p_color: return Judgement.PASS
	var deltaTime = pressed_ms - get_data().time
	if abs(deltaTime) > WILD_MS: return Judgement.PASS
	var raw_judgement = (
		Judgement.VEXATONIC if abs(deltaTime) <= VEXATONIC_MS else
		Judgement.SPARKLIC if abs(deltaTime) <= SPARKLIC_MS else
		Judgement.WILD
	)
	var judgement = Judgement.VEXATONIC if (get_data().adjusted == 1 and raw_judgement != Judgement.VEXATONIC) else raw_judgement
	var fs = (
		Fastslow.NOTHING if judgement == Judgement.MISS else
		Fastslow.NOTHING if judgement == Judgement.VEXATONIC and abs(deltaTime) <= CRITICAL_MS else
		Fastslow.FAST if deltaTime < 0.0 else
		Fastslow.SLOW
	)
	is_hit = true
	spread_judgement(judgement, self, false, fs)
	return judgement

func process_color(): 
	body.modulate = GameColors.PROCESSED_COLORS[get_data().color]

func process_missed_color():
	body.modulate = GameColors.MISSED_COLORS[get_data().color]

func spread_judgement(judgement: int, note: Note, is_long_end: bool, fastslow: Fastslow = Fastslow.NOTHING):
	judgement_spread.emit(judgement, note, is_long_end, fastslow)
	if judgement == Judgement.MISS:
		note.process_missed_color()
		if note.is_marker:
			note.get_parent().process_connector_miss()
	else:
		note.process_color()

func get_data() -> NoteData:
	if is_marker:
		return get_parent().data
	else:
		return data

# 롱노트 전용 메서드 스텁 — LongNote에서 오버라이드
func get_marker() -> Note:
	if (get_data().type not in [1, 2]):
		return null
	for child in get_children():
		if child is Note:
			return child
	return null

func set_line():
	var note_data = get_data()
	
	if note_data.adjusted and not is_marker:
		line.modulate = GameColors.ADJUSTED_LINE_COLORS[note_data.color]
	else:
		line.modulate = GameColors.LINE_COLORS[note_data.color]
	
func set_line_scale():
	line.points = PackedVector2Array([
		Vector2(-(0.5 * GameConstants.NOTE_WIDTH + 2), 30.0 * PlayerManager.display.note_width_scale()),
		Vector2(0.5 * GameConstants.NOTE_WIDTH, 30.0 * PlayerManager.display.note_width_scale()),
		Vector2(0.5 * GameConstants.NOTE_WIDTH, -30.0 * PlayerManager.display.note_width_scale()),
		Vector2(-0.5 * GameConstants.NOTE_WIDTH, -30.0 * PlayerManager.display.note_width_scale()),
		Vector2(-0.5 * GameConstants.NOTE_WIDTH, 30.0 * PlayerManager.display.note_width_scale())
	])

func set_width():
	body.scale.y = PlayerManager.display.note_width_scale()

func start_hold(_is_left: bool, _time: float, _start_adjust: bool, _key_index: int = -1) -> void: pass
func release_hold(_is_left: bool, _time: float, _key_index: int = -1) -> void: pass
func get_is_holding(_is_left: bool, _key_index: int = -1) -> bool: return false
func is_holding_anyway() -> bool: return false
func finalize_hold_time(_end_time: float) -> void: pass
