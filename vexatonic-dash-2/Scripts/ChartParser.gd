class_name ChartParser

class ParseResult:
	var error: String
	var line: int

	func _init(message := "", line_number := 0):
		error = message
		line = line_number


static func parse(chart_dir: String, difficulty: int) -> LevelData:
	var data = LevelData.new()
	
	parse_metadata(chart_dir, data.metadata)
	
	# 채보 파싱
	var chart_path = chart_dir + "/" + GameConstants.DIFFICULTY_NAMES[difficulty] + ".txt"
	parse_chart(chart_path, data, false)
	
	return data

static func parse_metadata(chart_dir:String, metadata: LevelMetaData):
	var meta_file = FileAccess.open(chart_dir + "/METADATA.txt", FileAccess.READ)
	if meta_file == null:
		push_error("ERROR: METADATA.txt를 열 수 없습니다.: " + chart_dir)
		return null
	
	while not meta_file.eof_reached():
		var line = meta_file.get_line().strip_edges()
		if line.is_empty() or line.begins_with("#"):
			continue
		var parts = line.split(" ", true, 1)
		match parts[0]:
			"NAME":   metadata.name = parts[1]
			"ARTIST": metadata.artist = parts[1]
			"MUSIC":  metadata.music_path = parts[1]
			"LEVEL":  
				parts = line.split(" ")
				metadata.difficulty = [int(parts[1]), int(parts[2]), int(parts[3])]
			"LENGTH": metadata.length = int(parts[1])

static func parse_chart(chart_path: String, data: LevelData, is_editor: bool) -> ParseResult:
	var chart_file = FileAccess.open(chart_path, FileAccess.READ)
	if chart_file == null:
		if not is_editor:
			push_error("ERROR: 채보 파일을 열 수 없습니다.: " + chart_path)
		return ParseResult.new("Cannot open chart file.")

	var current_lane: Lane = null
	var line_number := 0
	var has_initial_bpm := false
	var note_lines: Array[int] = []
	var file_size := chart_file.get_length()
	while chart_file.get_position() < file_size:
		var line = chart_file.get_line().strip_edges()
		line_number += 1
		if chart_file.get_error() not in [OK, ERR_FILE_EOF] or (chart_file.eof_reached() and chart_file.get_position() < file_size):
			return ParseResult.new("Cannot read chart file.", line_number)
		if line.is_empty() or line.begins_with("#"):
			continue
		var parts = line.replace("\t", " ").split(" ", false)

		# 에디터는 다시 저장할 파일이므로, 해석하지 못한 행을 건너뛰면 안 된다.
		if is_editor:
			var error := _validate_editor_row(parts, current_lane)
			if not error.is_empty():
				return ParseResult.new(error, line_number)

		if parts[0] == "LANE":
			var index = int(parts[1])
			if is_editor and Lane.find_lane(data.lanes, index) != null:
				return ParseResult.new("Duplicate lane ID.", line_number)
			var is_init = int(parts[2]) == 1
			current_lane = Lane.new(index, is_init)
			data.lanes.append(current_lane)
			continue
		
		if parts[0] == "END":
			current_lane = null
			continue
		
		if current_lane and parts.size() == 2:
			var new_keyframe = Keyframe.new(float(parts[0]), float(parts[1]))
			new_keyframe.set_lane(current_lane.lane_index)
			current_lane.add_keyframe(new_keyframe)
			continue
		
		if current_lane == null and parts[0] in Trigger.TYPE_STRING:
			var trigger_type
			match parts[0]:
				"MOVE":   trigger_type = Trigger.TYPE.Move
				"ROTATE": trigger_type = Trigger.TYPE.Rotate
				"ZOOM":   trigger_type = Trigger.TYPE.Zoom
				"BPM": trigger_type = Trigger.TYPE.BPM
				"SPEED": trigger_type = Trigger.TYPE.Speed
				"MOVEX": trigger_type = Trigger.TYPE.MoveX
				_:
					push_error("PARSE ERROR: UNKNOWN TRIGGER TYPE")
			if is_editor:
				if trigger_type == Trigger.TYPE.BPM and float(parts[1]) == 0.0:
					has_initial_bpm = true
				data.triggers.append(EditorTrigger.new(trigger_type, float(parts[1]), float(parts[2]), float(parts[3]),float(parts[4])))
			elif (trigger_type != Trigger.TYPE.BPM):
				data.triggers.append(Trigger.new(trigger_type, float(parts[1]), float(parts[2]), float(parts[3])))
			continue

		
		if current_lane == null and parts.size() >= 5:
			if is_editor:
				note_lines.append(line_number)
			var adjusted = int(parts[5]) if parts.size() >= 6 else 0
			var note_type = int(parts[2])
			var end_t = float(parts[3]) if note_type >= 1 else float(parts[0])
			if note_type == 2:
				adjusted = 1
			data.noteDatas.append(NoteData.new(float(parts[0]), int(parts[1]), note_type, \
			end_t, int(parts[4]), adjusted))

	if is_editor:
		if current_lane != null:
			return ParseResult.new("Missing END.", line_number)
		if not has_initial_bpm:
			return ParseResult.new("Missing BPM at 0 ms.")
		# 노트보다 뒤에 선언된 레인도 확인할 수 있도록 파일을 모두 읽고 검사한다.
		for i in range(data.noteDatas.size()):
			var note := data.noteDatas[i]
			var lane := Lane.find_lane(data.lanes, note.lane)
			if lane == null:
				return ParseResult.new("Unknown lane ID.", note_lines[i])
			if (note.time < lane.get_start_time() - GameConstants.EPSILON
					or note.end_time > lane.get_end_time() + GameConstants.EPSILON):
				return ParseResult.new("Note outside lane.", note_lines[i])
	return ParseResult.new()


static func _validate_editor_row(parts: PackedStringArray, lane: Lane) -> String:
	if parts[0] == "LANE":
		if lane != null or parts.size() != 3 or not parts[1].is_valid_int() or parts[2] not in ["0", "1"]:
			return "Invalid LANE."
	elif parts[0] == "END":
		if lane == null or parts.size() != 1 or lane.keyframes.size() < 2:
			return "Invalid lane or END."
	elif lane != null:
		if parts.size() != 2 or not _valid_number(parts[0]) or not _valid_number(parts[1]):
			return "Invalid keyframe."
		var point := Vector2(float(parts[0]), float(parts[1]))
		if not point.is_finite() or point.x < 0:
			return "Invalid keyframe."
		if not lane.keyframes.is_empty() and point.x - lane.get_end_time() < GameConstants.EPSILON:
			return "Invalid keyframe time."
	elif parts[0] in Trigger.TYPE_STRING:
		if parts.size() != 5:
			return "%s needs 5 fields." % parts[0]
		for i in range(1, 5):
			if not _valid_number(parts[i]):
				return "Invalid trigger value."
		if parts[0] == "BPM" and (float(parts[1]) < 0 or float(parts[2]) <= 0):
			return "Invalid BPM."
	else:
		if parts.size() not in [5, 6] or not _valid_number(parts[0]) or not _valid_number(parts[3]):
			return "Invalid note."
		if (parts[1] not in ["0", "1", "2", "3"] or parts[2] not in ["0", "1", "2"]
				or not parts[4].is_valid_int()):
			return "Invalid note fields."
		if parts.size() == 6 and parts[5] not in ["0", "1"]:
			return "Invalid Adjusted flag."
		if parts[2] != "0" and float(parts[3]) <= float(parts[0]):
			return "Invalid note end time."
	return ""


static func _valid_number(value: String) -> bool:
	return value.is_valid_float() and is_finite(float(value))
