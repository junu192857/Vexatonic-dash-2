extends Node

signal player_changed
signal storage_failed(part: StringName, error: Error)

var data := PlayerData.new()
var profile: PlayerProfile:
	get: return data.profile
var gameplay: GameplaySettings:
	get: return data.settings.gameplay
var audio: AudioSettings:
	get: return data.settings.audio
var display: DisplaySettings:
	get: return data.settings.display
var records: PlayerRecords:
	get: return data.records
var progress: PlayerProgress:
	get: return data.progress

var _store: PlayerStore
var _read_only: Array[StringName] = []


func _ready() -> void:
	ServerAPI.account_changed.connect(_activate)
	_activate(ServerAPI.user_id if ServerAPI.is_logged_in() else "", "")


func _activate(user_id: String, nickname: String) -> void:
	_store = PlayerStore.new(user_id)
	data = PlayerData.new()
	_read_only.clear()
	for part in PlayerData.PARTS:
		var err := _store.read_part(part, data)
		if err != OK:
			# 손상되거나 더 새 버전인 영역만 보호한다. 다른 영역은 계속 사용한다.
			_read_only.append(part)
			_report(part, err)
	audio.apply_volume()
	if &"profile" not in _read_only and not nickname.is_empty() and profile.nickname != nickname:
		profile.nickname = nickname
		save_part(&"profile")
	player_changed.emit()


func save_part(part: StringName) -> Error:
	if part in _read_only:
		return _report(part, ERR_UNAVAILABLE)
	if part not in PlayerData.PARTS:
		return _report(part, ERR_INVALID_PARAMETER)
	var err := _store.write_part(part, data.get(part))
	return _report(part, err) if err != OK else OK


func _report(part: StringName, err: Error) -> Error:
	push_error("플레이어 데이터 처리 실패 %s (%s)" % [part, error_string(err)])
	storage_failed.emit(part, err)
	return err
