extends RefCounted

const START_ID := 1
const END_ID := -1

class Entry:
	var source_line: int
	var next_id: int
	var text: String
	var phase := -1
	var args := PackedStringArray()
	var skip_target := END_ID


var entries: Dictionary[int, Entry] = {}
var _header := RegEx.create_from_string(r"^(-?\d+)\s+(-?\d+)\s+(.+)$")
var _token := RegEx.create_from_string(r'"(?:\\.|[^"\\])*"|\S+')


func load_file(path: String) -> bool:
	entries.clear()
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("스토리 파일을 열 수 없습니다: %s" % path)
		return false

	var numbered := false
	var source_line := 0
	var previous: Entry
	while file.get_position() < file.get_length():
		source_line += 1
		var line := file.get_line().strip_edges()
		if line.is_empty():
			continue
		var header := _header.search(line)
		if entries.is_empty():
			numbered = header != null
		elif numbered != (header != null):
			push_error("%s:%d: 한 파일에 ID 형식과 기존 형식을 함께 사용할 수 없습니다." % [path, source_line])
			return false

		var entry := Entry.new()
		entry.source_line = source_line
		var id: int
		if numbered:
			id = header.get_string(1).to_int()
			entry.next_id = header.get_string(2).to_int()
			entry.text = header.get_string(3)
		else:
			# 번호가 없는 기존 대화는 로딩할 때만 순차적인 링크를 생성한다.
			id = entries.size() + START_ID
			if previous != null:
				previous.next_id = id
			entry.next_id = END_ID
			entry.text = line

		if id < 0:
			push_error("%s:%d: 스토리 ID는 0 이상이어야 합니다." % [path, source_line])
			return false
		if entries.has(id):
			push_error("%s: 스토리 ID %d 중복 (%d행, %d행)" % [path, id, entries[id].source_line, source_line])
			return false
		var is_command := entry.text == "PHASE" or entry.text.begins_with("PHASE ") or entry.text.begins_with("PHASE\t")
		if is_command and not _parse_phase(entry):
			push_error("%s:%d: 잘못된 명령: %s" % [path, source_line, entry.text])
			return false
		entries[id] = entry
		previous = entry

	# 파일 뒤쪽의 ID도 참조할 수 있으므로 모두 읽은 뒤 검사한다.
	if not entries.has(START_ID):
		push_error("%s: 스토리 시작 ID 누락 (%d)" % [path, START_ID])
		return false
	for id in entries:
		var entry := entries[id]
		if entry.next_id != END_ID and not entries.has(entry.next_id):
			push_error("%s:%d: ID %d의 다음 ID 누락 (%d)" % [path, entry.source_line, id, entry.next_id])
			return false
	return true


# PHASE 인자만 분리한다. 큰따옴표 안의 공백과 #은 문구의 일부이다.
func _parse_phase(entry: Entry) -> bool:
	var tokens := _token.search_all(entry.text)
	if tokens.size() < 2 or not tokens[1].get_string().is_valid_int():
		return false
	entry.phase = tokens[1].get_string().to_int()
	for i in range(2, tokens.size()):
		var word := tokens[i].get_string()
		if word.begins_with("#"):
			break
		# PHASE 7 true [목적지 ID] ["안내 문구"]. 따옴표로 감싼 숫자는 문구다.
		if entry.phase == 7 and i == 3 and word.is_valid_int():
			entry.skip_target = word.to_int()
			continue
		if word.begins_with('"'):
			if word.length() < 2 or not word.ends_with('"'):
				return false
			word = word.substr(1, word.length() - 2).c_unescape()
		entry.args.append(word)
	match entry.phase:
		0, 1, 2, 3, 4, 5:
			return true
		6:
			return entry.args.size() >= 2
		7:
			return not entry.args.is_empty() and entry.args[0] in ["true", "false"]
		_:
			return false
