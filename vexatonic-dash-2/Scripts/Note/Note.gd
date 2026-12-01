extends Node2D
class_name Note


const CRITICAL_MS = 17
const VEXATONIC_MS = 42
const SPARKLIC_MS = 84
const WILD_MS = 126

enum Judgement { VEXATONIC = 0, SPARKLIC = 1, WILD = 2, MISS = 3, PASS = 4 }
enum Fastslow { NOTHING = 0, FAST = 1, SLOW = 2 }
signal judgement_spread(judgement: int, note: Note, is_long_end: bool, fastslow: Fastslow)

@onready var sprite:Sprite2D = $Sprite2D
@onready var line:Line2D = $AdjustLine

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
	if (data.type == 2 and is_marker):
		sprite.modulate = Color(1,1,1)
	else:
		sprite.modulate = Setting.UNPROCESSED_COLORS[get_data().color]

func process_input(p_color: int, pressed_ms: float) -> int:
	if is_hit: return Judgement.PASS
	if data.color != p_color: return Judgement.PASS
	var deltaTime = pressed_ms - data.time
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
	sprite.modulate = Setting.PROCESSED_COLORS[get_data().color]

func process_missed_color():
	sprite.modulate = Setting.MISSED_COLORS[get_data().color]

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
	if (data.type not in [1, 2]):
		return null
	for child in get_children():
		if child is Note:
			return child
	return null

func set_line():
	line.modulate = Color(0.812, 0.225, 0.0, 1.0)
	line.width = 6.0
	line.visible = true
	
func set_line_scale():
	line.points = PackedVector2Array([
		Vector2(-14.0, 30.0 * Setting.note_width_scale()),
		Vector2(12.0, 30.0 * Setting.note_width_scale()),
		Vector2(12.0, -30.0 * Setting.note_width_scale()),
		Vector2(-12.0, -30.0 * Setting.note_width_scale()),
		Vector2(-12.0, 30.0 * Setting.note_width_scale())
	])

func start_hold(_is_left: bool, _time: float, _start_adjust: bool) -> void: pass
func release_hold(_is_left: bool, _time: float) -> void: pass
func get_is_holding(_is_left: bool) -> bool: return false
func is_holding_anyway() -> bool: return false
func finalize_hold_time(_end_time: float) -> void: pass
