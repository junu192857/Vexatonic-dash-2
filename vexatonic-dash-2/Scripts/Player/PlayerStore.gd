extends RefCounted
class_name PlayerStore

var root: String


func _init(user_id: String) -> void:
	var slot := "guest" if user_id.is_empty() else user_id.sha256_text()
	root = "user://players/" + slot + "/"


# 계정 전환이나 연속 저장 시 경로가 같은 이전 리소스를 재사용하지 않는다.


func _read(path: String, expected: PlayerSection) -> PlayerSection:
	var value := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as PlayerSection
	if value == null or value.get_script() != expected.get_script():
		return null
	return value


func read_part(part: StringName, player: PlayerData) -> Error:
	if part not in PlayerData.PARTS:
		return ERR_INVALID_PARAMETER
	var path := root + str(part) + ".res"
	var backup := root + str(part) + ".bak.res"
	var expected: PlayerSection = player.get(part)
	var value: PlayerSection
	if FileAccess.file_exists(path):
		value = _read(path, expected)
	elif not FileAccess.file_exists(backup):
		# 새 계정 또는 이후 버전에서 처음 추가된 영역.
		return write_part(part, expected)

	var err := value.prepare() if value != null else ERR_FILE_CORRUPT
	if err == ERR_FILE_CORRUPT and FileAccess.file_exists(backup):
		value = _read(backup, expected)
		if value == null:
			return ERR_FILE_CORRUPT
		err = value.prepare()
		if err == OK:
			# 복구할 때는 손상된 원본으로 정상 백업을 덮어쓰지 않는다.
			err = write_part(part, value, false)
			if err == OK:
				push_warning("플레이어 데이터 백업 복구 완료 " + path)
	if err != OK:
		return err
	player.set(part, value)
	return OK


func write_part(part: StringName, value: PlayerSection, keep_previous := true) -> Error:
	if part not in PlayerData.PARTS:
		return ERR_INVALID_PARAMETER
	var err := DirAccess.make_dir_recursive_absolute(root)
	if err != OK:
		return err
	var path := root + str(part) + ".res"
	var temp := root + str(part) + ".tmp.res"
	var backup := root + str(part) + ".bak.res"
	err = ResourceSaver.save(value, temp)
	if err != OK:
		return err
	var check := _read(temp, value)
	if check == null or check.prepare() != OK:
		return ERR_FILE_CORRUPT
	if keep_previous and FileAccess.file_exists(path):
		err = DirAccess.copy_absolute(path, backup)
		if err != OK:
			return err
	return DirAccess.rename_absolute(temp, path)
