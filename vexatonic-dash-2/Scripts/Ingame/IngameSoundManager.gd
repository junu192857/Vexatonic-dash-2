extends Node
class_name IngameSoundManager

# 음원은 RhythmScene의 각 AudioStreamPlayer의 Stream에 지정한다.
@onready var tap_player: AudioStreamPlayer = $TapSound
@onready var guide_player: AudioStreamPlayer = $GuideSound
@onready var judgement_player: AudioStreamPlayer = $JudgementSound

var _guide_times := PackedFloat64Array()
var _next_guide := 0


func setup_guides(notes: Array[NoteData]) -> void:
	_guide_times.clear()
	_next_guide = 0
	if not Setting.guide_sound or guide_player.stream == null:
		return
	# 판정 보정 전의 시작 시각만 복사한다. 원본 채보는 레인별로 정렬되어 있다.
	for note in notes:
		_guide_times.append(note.time - Setting.guide_sound_offset)
	_guide_times.sort()


func has_pending_guides() -> bool:
	return _next_guide < _guide_times.size()


func update_guides(output_time_ms: float) -> void:
	# 입력 결과와 무관하게 전진한다. 한 프레임에 지나간 시각도 놓치지 않는다.
	while has_pending_guides() and _guide_times[_next_guide] <= output_time_ms:
		var start := _guide_times[_next_guide]
		_next_guide += 1
		# 동시타는 같은 소리가 겹쳐 커지지 않도록 한 번만 재생한다.
		while has_pending_guides() and _guide_times[_next_guide] - start < Setting.EPSILON:
			_next_guide += 1
		if Setting.guide_sound and guide_player.stream != null:
			guide_player.play()


func catch_judgement(judgement: int, _note: Note, is_long_end: bool, _fastslow: Note.Fastslow) -> void:
	if judgement == Note.Judgement.PASS:
		return
	# 판정 효과음에 해당하면 아직 음원이 비어 있어도 탭음으로 대체하지 않는다.
	if _uses_judgement_sound(judgement):
		if judgement_player.stream != null:
			judgement_player.play()
	elif not is_long_end and judgement != Note.Judgement.MISS and Setting.tap_sound and tap_player.stream != null:
		tap_player.play()


func _uses_judgement_sound(judgement: int) -> bool:
	match Setting.judgement_sound_effect:
		Setting.JUDGEMENT_SFX.SparklicBelow:
			return judgement >= Note.Judgement.SPARKLIC
		Setting.JUDGEMENT_SFX.WildBelow:
			return judgement >= Note.Judgement.WILD
		Setting.JUDGEMENT_SFX.Miss:
			return judgement == Note.Judgement.MISS
	return false
