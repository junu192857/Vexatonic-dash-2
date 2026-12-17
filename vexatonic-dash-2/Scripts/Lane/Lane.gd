class_name Lane

var lane_index: int
var keyframes: Array[Keyframe]
var notes: Array[Note]

var note_index: int
var is_init: bool

var editor_connectors: Array[EConnector]

var character: Character
var pending_jump_notes: Array[Note] = []

func _init(p_index: int, p_is_init: bool):
	lane_index = p_index
	is_init = p_is_init
	note_index = 0

func adjust_keyframe(note_time: float, note_height: float):
	var note_posx = PositionCalculator.get_posx_from_time(note_time)
	var first_time = PositionCalculator.get_time_from_posx(note_posx - GameConstants.NOTE_WIDTH / 2.0)
	var second_time = PositionCalculator.get_time_from_posx(note_posx + GameConstants.NOTE_WIDTH / 2.0)
	var first_keyframe = Keyframe.new(first_time, note_height)
	var second_keyframe = Keyframe.new(second_time, note_height)
	var deleted = delete_middle_keyframe(first_time, second_time)
	insert_keyframe(first_keyframe)
	insert_keyframe(second_keyframe)
	if (deleted != null):
		if (deleted.kf.y != note_height):
			var deleted2 = delete_middle_keyframe(second_time, second_time + GameConstants.EPSILON)
			if deleted2 != null:
				insert_keyframe(Keyframe.new(second_time + GameConstants.EPSILON, deleted2.kf.y))
			else:
				insert_keyframe(Keyframe.new(second_time + GameConstants.EPSILON, deleted.kf.y))

func add_keyframe(keyframe: Keyframe):
	delete_middle_keyframe(keyframe.kf.x - GameConstants.EPSILON, keyframe.kf.x + GameConstants.EPSILON)
	keyframe.set_lane(lane_index)
	keyframes.append(keyframe)

func insert_keyframe(keyframe: Keyframe):
	var time = keyframe.kf.x
	delete_middle_keyframe(time - GameConstants.EPSILON, time + GameConstants.EPSILON)
	keyframe.set_lane(lane_index)
	for i in range(keyframes.size()):
		if keyframes[i].kf.x > time:
			keyframes.insert(i, keyframe)
			return
	keyframes.append(keyframe)

func delete_middle_keyframe(time1: float, time2: float):
	var deleted = keyframes.filter(func(kf: Keyframe): return kf.kf.x > time1 and kf.kf.x < time2)
	keyframes = keyframes.filter(func(kf: Keyframe): return kf.kf.x <= time1 or kf.kf.x >= time2)

	if deleted.is_empty():
		return null

	deleted.sort_custom(func(a: Keyframe, b: Keyframe): return a.kf.x < b.kf.x)
	return deleted[-1]

func print_data():
	print("INDEX: %d" % lane_index)
	for kf: Keyframe in keyframes:
		print("time: %f and height: %f" % [kf.kf.x, kf.kf.y])
	print("Note Count:%d" % notes.size())
	for note: Note in notes:
		print("Note: time %f, color %d, type %d" % [note.get_data().time, note.get_data().color, note.get_data().type])

func check_note_error() -> bool:
	var lane_start = keyframes[0].kf.x
	var lane_end = keyframes[-1].kf.x

	for note: Note in notes:
		if (note.get_data().time < lane_start or note.get_data().time > lane_end):
			push_error("ERROR: 레인 시작 전 또는 종료 후에 노트가 있습니다.")
			return true
		if (note.get_data().type == 1 and note.get_end_time() > lane_end):
			push_error("ERROR: 롱노트의 끝점이 레인 끝 이후입니다")
			return true
	return false

func get_height(time_ms: float) -> float:
	if time_ms < keyframes[0].kf.x:
		var delta = keyframes[0].kf.x - time_ms
		if (!is_init):
			if 0 < delta and delta < GameConstants.EPSILON:
				time_ms += GameConstants.EPSILON
			else:
				push_error("ERROR: 레인 %d 시작 전에는 높이를 찾을 수 없습니다. (time: %sms)" % [lane_index, time_ms])
				return 0.0
		else:
			return keyframes[0].kf.y

	if time_ms > keyframes[-1].kf.x:
		var delta = time_ms - keyframes[-1].kf.x
		if 0 < delta and delta < GameConstants.EPSILON:
			time_ms -= GameConstants.EPSILON
		else:
			push_error("ERROR: 레인 %d 종료 후에는 높이를 찾을 수 없습니다. (last_lane_time: %s) (time: %sms)" % [lane_index, keyframes[-1].kf.x, time_ms])
			return 0.0

	for i in range(keyframes.size() - 1):
		var kf_curr = keyframes[i]
		var kf_next = keyframes[i + 1]

		if time_ms >= kf_curr.kf.x and time_ms <= kf_next.kf.x:
			var t = (time_ms - kf_curr.kf.x) / (kf_next.kf.x - kf_curr.kf.x)
			return lerpf(kf_curr.kf.y, kf_next.kf.y, t)

	return 0.0

func add_note(note: Note):
	notes.append(note)

func sort_notes():
	notes.sort_custom(func(a: Note, b: Note): return a.get_data().time < b.get_data().time)

func get_start_time():
	return keyframes[0].kf.x

func get_end_time():
	return keyframes[-1].kf.x

func add_editor_connector(connector: EConnector):
	editor_connectors.append(connector)

func insert_editor_connector(connector: EConnector):
	for i in range(editor_connectors.size()):
		if editor_connectors[i].start_keyframe.kf.x > connector.start_keyframe.kf.x:
			editor_connectors.insert(i, connector)
			return
	editor_connectors.append(connector)

func find_editor_connector(keyframe: Keyframe):
	for connector in editor_connectors:
		pass

func _on_jump_character(judgement: int, note: Note, is_long_end: bool, fastslow: Note.Fastslow):
	if character != null:
		character.start_jump(note, judgement == Note.Judgement.MISS)

static func find_lane(lanes: Array[Lane], index: int) -> Lane:
	for lane: Lane in lanes:
		if (lane.lane_index == index):
			return lane
	return null

static func sort_lanes(lanes: Array[Lane]):
	lanes.sort_custom(func(a: Lane, b: Lane): return a.keyframes[0].kf.x < b.keyframes[0].kf.x)

static func find_free_index(lanes: Array[Lane]) -> int:
	if lanes.is_empty():
		return 0

	var used_indices = lanes.map(func(lane: Lane): return lane.lane_index)
	var i = 0
	while i in used_indices:
		i += 1
	return i
