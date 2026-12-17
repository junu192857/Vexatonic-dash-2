extends Node
class_name IngameSoundManager

@export var tap_stream: AudioStream
@export var guide_stream: AudioStream

@onready var note_player: AudioStreamPlayer = $NoteSound
@onready var judgement_player: AudioStreamPlayer = $JudgementSound

var _mode: GameEnums.NOTE_SOUND = GameEnums.NOTE_SOUND.Off
var _guide_times := PackedFloat64Array()
var _next_guide := 0


func setup(notes: Array[NoteData]) -> void:
	_mode = PlayerManager.audio.note_sound
	_guide_times.clear()
	_next_guide = 0
	match _mode:
		GameEnums.NOTE_SOUND.Tap:
			note_player.stream = tap_stream
			return
		GameEnums.NOTE_SOUND.Off:
			note_player.stream = null
			return
		GameEnums.NOTE_SOUND.Guide:
			note_player.stream = guide_stream

	if note_player.stream == null:
		return
	# 판정 오프셋 적용 전의 채보에서 시작점과 롱노트 끝점을 시간순으로 모은다.
	for note in notes:
		_guide_times.append(note.time - PlayerManager.audio.guide_sound_offset)
		if note.type == 1:
			_guide_times.append(note.end_time - PlayerManager.audio.guide_sound_offset)
	_guide_times.sort()


func has_pending_guides() -> bool:
	return _next_guide < _guide_times.size()


func update_guides(output_time_ms: float) -> void:
	# 입력 결과와 무관하게 전진한다. 한 프레임에 지나간 시각도 놓치지 않는다.
	while has_pending_guides() and _guide_times[_next_guide] <= output_time_ms:
		var start := _guide_times[_next_guide]
		_next_guide += 1
		# 동시타는 같은 소리가 겹쳐 커지지 않도록 한 번만 재생한다.
		while has_pending_guides() and _guide_times[_next_guide] - start < GameConstants.EPSILON:
			_next_guide += 1
		note_player.play()


func catch_judgement(judgement: int, _note: Note, _is_long_end: bool, _fastslow: Note.Fastslow) -> void:
	if judgement == Note.Judgement.PASS:
		return
	# 판정 효과음에 해당하면 아직 음원이 비어 있어도 탭음으로 대체하지 않는다.
	if _uses_judgement_sound(judgement):
		if judgement_player.stream != null:
			judgement_player.play()
	elif _mode == GameEnums.NOTE_SOUND.Tap and judgement != Note.Judgement.MISS and note_player.stream != null:
		note_player.play()


func _uses_judgement_sound(judgement: int) -> bool:
	match PlayerManager.audio.judgement_sound_effect:
		GameEnums.JUDGEMENT_SFX.SparklicBelow:
			return judgement >= Note.Judgement.SPARKLIC
		GameEnums.JUDGEMENT_SFX.WildBelow:
			return judgement >= Note.Judgement.WILD
		GameEnums.JUDGEMENT_SFX.Miss:
			return judgement == Note.Judgement.MISS
	return false
