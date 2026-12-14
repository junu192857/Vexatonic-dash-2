class_name NoteHolder

var notes: Array[Note]
var color: int
var accepts_any_color: bool = false
var current_index: int
var earliest_unprocessed_index: int
var current_note: Note

func _init(p_color: int, p_accepts_any_color: bool = false):
	notes = []
	current_index = 0
	earliest_unprocessed_index = 0
	color = p_color
	accepts_any_color = p_accepts_any_color

func sort_notes():
	notes.sort_custom(func(a: Note, b: Note):
		return a.get_data().time < b.get_data().time
	)
	if not notes.is_empty():
		current_note = notes[0]

# 매 프레임 호출: 처리 안 된 롱노트 끝점 체크 + current_note Miss 체크
func check_miss(time: float):
	# [eu, ci) 범위의 롱노트 끝점 체크 (current_note 이전)
	for i in range(earliest_unprocessed_index, current_index):
		if i >= notes.size():
			break
		var note = notes[i]
		if note.get_data().type == 0 and not note.is_hit and time >= note.get_data().time + Note.WILD_MS:
			_force_start_miss(note)
		elif note.get_data().type == 1 and not note.end_judged and time >= note.get_data().end_time:
			_judge_long_end(note)
	_advance_earliest_unprocessed(time)

	if notes.size() - 1 < current_index:
		return

	# current_note가 롱노트이고 end_time 경과
	if current_note.get_data().type == 1 and not current_note.end_judged and time >= current_note.get_data().end_time:
		_judge_long_end(current_note)
		move_to_next_note()
		_advance_earliest_unprocessed()
		return


	# 시작점 윈도우 경과 → Miss
	while (current_index < notes.size() and not current_note.is_hit and time > current_note.get_data().time + Note.WILD_MS):
		_force_start_miss(current_note)
		move_to_next_note()
		_advance_earliest_unprocessed()

# 완전히 처리된 노트를 earliest_unprocessed_index에서 건너뜀
# 단노트: is_hit 시 완료 / 롱노트: end_judged 시 완료
func _advance_earliest_unprocessed(time: float = 0):
	while earliest_unprocessed_index < notes.size():
		var note = notes[earliest_unprocessed_index]
		var done = (note.get_data().type == 1 and note.end_judged) or \
				   (note.get_data().type != 1 and note.is_hit)
		if done:
			earliest_unprocessed_index += 1
		else:
			break

func _force_start_miss(note: Note):
	if note.is_hit:
		return
	if note is LongNote:
		note.previously_clicked = 0
	note.is_hit = true
	note.spread_judgement(Note.Judgement.MISS, note, false)

# end_time 도달 시 끝점 판정. 시작점 미처리이면 강제 MISS 후 끝점 판정.
func _judge_long_end(note: Note):
	if note.end_judged:
		return
	note.end_judged = true
	if not note.is_hit:
		(note as LongNote).previously_clicked = 0
		note.is_hit = true
		note.spread_judgement(Note.Judgement.MISS, note, false)
	if note.is_holding_anyway():
		note.finalize_hold_time(note.get_data().end_time)
		note.spread_judgement(Note.Judgement.VEXATONIC, note.get_marker(), true)
		note.update_last_hold_visual()
	else:
		note.spread_judgement(Note.Judgement.MISS, note.get_marker(), true)

# 동타 보정: 일반 모드는 다음 1개, 초보자 모드는 다음 5개 노트까지 탐색한다.
func _hold_lookahead() -> int:
	return 5 if accepts_any_color else 1


func _hold_key_mask(is_left: bool, key_index: int) -> int:
	return 1 << (key_index if key_index >= 0 else (0 if is_left else 1))


func _remember_previous_clicks(time: float, key_mask: int) -> void:
	for i in range(current_index, mini(notes.size(), current_index + _hold_lookahead())):
		var note = notes[i]
		if time < note.get_data().time - Note.WILD_MS:
			break # 시각순이므로 이후 노트도 판정 범위 밖이다.
		if note is LongNote and not note.is_hit and not note.end_judged and time <= note.get_data().time + Note.WILD_MS:
			note.previously_clicked |= key_mask


# 키 누름: [eu, ci) 범위 롱노트 재홀드 + current_note 시작점 판정
func process_input(time: float, is_left: bool, key_index: int = -1):
	for i in range(earliest_unprocessed_index, current_index):
		if i >= notes.size():
			break
		var note = notes[i]
		if note.get_data().type == 1 and not note.end_judged and time <= note.get_data().end_time:
			note.start_hold(is_left, time, false, key_index)

	if notes.size() - 1 < current_index:
		return
	
	# 초보자 모드에서도 점프 노트는 전용 큐에 남는다.
	var input_color = current_note.get_data().color if accepts_any_color else color
	var judgement = current_note.process_input(input_color, time)
	
	if judgement != Note.Judgement.PASS:
		if current_note.get_data().type == 1:
			current_note.start_hold(is_left, time, true, key_index)
			(current_note as LongNote).apply_previous_clicks(key_index)
		if move_to_next_note():
			_remember_previous_clicks(time, _hold_key_mask(is_left, key_index))
		_advance_earliest_unprocessed()
	elif current_note.get_data().type == 1:
		# 시작점 윈도우 밖이지만 노트 지속 구간 내: 홀드 추적 시작
		if time >= current_note.get_data().time and time <= current_note.get_data().end_time:
			current_note.start_hold(is_left, time, false, key_index)

# 키 뗌: 진행 중인 롱노트 및 동타 보정 대기 중인 롱노트의 해당 키만 해제한다.
func process_release(time: float, is_left: bool, key_index: int = -1):
	var upper = mini(current_index + _hold_lookahead() - 1, notes.size() - 1)
	var key_mask := _hold_key_mask(is_left, key_index)
	for i in range(earliest_unprocessed_index, upper + 1):
		var note = notes[i]
		if note.get_data().type != 1 or note.end_judged:
			continue
		if time >= note.get_data().time - Note.WILD_MS:
			# 시작 전이라도 판정 범위 안에서 뗀 키는 동타 보정 대상에서 제외한다.
			note.previously_clicked &= ~key_mask
		if note.get_is_holding(is_left, key_index):
			if time >= note.get_data().end_time - Note.WILD_MS and time <= note.get_data().end_time + Note.WILD_MS:
				note.end_judged = true
				note.release_hold(is_left, time, key_index)
				note.finalize_hold_time(note.get_data().end_time)
				note.spread_judgement(Note.Judgement.VEXATONIC, note.get_marker(), true)
				note.update_last_hold_visual()
			else:
				note.release_hold(is_left, time, key_index)
	_advance_earliest_unprocessed()

# 일시정지 시 호출: 시점만 처리되고 종점은 미처리인 롱노트를 전부 강제 Miss 처리
# (홀드 중이었다면 그 시점까지 Paint를 finalize한 뒤 Miss 처리)
func force_pause(time: float) -> void:
	for note in notes:
		if note.get_data().type != 1:
			continue
		if not note.is_hit:
			# 정지 중에는 입력 해제가 전달되지 않으므로 미처리 롱노트의 이전 클릭을 초기화한다.
			(note as LongNote).previously_clicked = 0
		if note.is_hit and not note.end_judged:
			_force_pause_miss(note, time)
	_advance_earliest_unprocessed(time)

func _force_pause_miss(note: Note, time: float) -> void:
	note.end_judged = true
	if note.is_holding_anyway():
		note.finalize_hold_time(time)
		#note.update_hold_visual()
	note.spread_judgement(Note.Judgement.MISS, note.get_marker(), true)

func move_to_next_note() -> bool:
	current_index += 1
	if notes.size() - 1 < current_index:
		return false
	current_note = notes[current_index]
	return true
	
func update_visuals(time: float) -> void:
	var upper = min(current_index, notes.size() - 1)
	for i in range(earliest_unprocessed_index, upper + 1):
		var note = notes[i]
		if note.get_data().type == 1:
			(note as LongNote).update_hold_visual(time)
