extends TextureRect

signal close_setting

enum SettingItem {
	Speed, SoundOffset, JudgeOffset, Gamemode, MirrorMode, TrackSkip,
	MasterVolume, NoteSound, GuideSoundOffset, JudgementSFX,
	ScoreDisplay, VexatonicDisplay, SparklicDisplay, WildDisplay, ComboDisplay, Cover1, Cover2, SameTimeNoteLine, NoteWidth,
	AlwaysShowTutorialPrompt, SuregiConnectorDisplay, NewbieMode,
}
enum Category { Gameplay, Sound, IngameDisplay, Etc }

const CATEGORY_ITEMS = [
	[SettingItem.Speed, SettingItem.SoundOffset, SettingItem.JudgeOffset, SettingItem.Gamemode, SettingItem.MirrorMode, SettingItem.TrackSkip, SettingItem.NewbieMode],
	[SettingItem.MasterVolume, SettingItem.NoteSound, SettingItem.GuideSoundOffset, SettingItem.JudgementSFX],
	[SettingItem.ScoreDisplay, SettingItem.VexatonicDisplay, SettingItem.SparklicDisplay, SettingItem.WildDisplay, SettingItem.ComboDisplay, SettingItem.Cover1, SettingItem.Cover2, SettingItem.SameTimeNoteLine, SettingItem.SuregiConnectorDisplay, SettingItem.NoteWidth],
	[SettingItem.AlwaysShowTutorialPrompt],
]

const ROW_HEIGHT = 52.0
const ROW_VALUE_WIDTH = 260.0

const ON_OFF_LABELS = ["OFF", "ON"]
const GAMEMODE_LABELS = ["TypeA", "TypeB", "TypeC"]
const GAMEMODE_INFO = [
	"TypeA: 캐릭터가 보입니다.",
	"TypeB: 판정선이 보입니다.",
	"TypeC: 노트가 위에서 내려옵니다. 판정선이 보이고 하얀색 플랫폼이 보이지 않습니다."
]
const TRACK_SKIP_LABELS = ["Off", "FVPP", "FV", "FC", "SSS", "SS", "S", "최고기록"]
const TRACK_SKIP_INFO = [
	"트랙 스킵을 사용하지 않습니다.",
	"Full Vexatonic과 Perfect Paint 중 하나라도 만족하지 못하게 되면 종료합니다.",
	"Full Vexatonic을 만족하지 못하게 되면 종료합니다.",
	"Full Combo를 만족하지 못하게 되면 종료합니다.",
	"SSS를 달성하지 못하게 되면 종료합니다.",
	"SS를 달성하지 못하게 되면 종료합니다.",
	"S를 달성하지 못하게 되면 종료합니다.",
	"자신의 최고기록을 달성하지 못하게 되면 종료합니다.",
]
const NOTE_SOUND_INFO = [
	"노트를 실제로 처리했을 때 효과음을 재생합니다.",
	"노트를 처리해야 하는 타이밍일 때 효과음을 재생합니다.",
	"노트 처리음을 끕니다.",
]
const JUDGEMENT_SFX_LABELS = ["Sparklic 이하", "Wild 이하", "Miss", "Off"]
const JUDGEMENT_DISPLAY_LABELS = ["전체", "판정만", "Fast/Slow만", "Off"]
const SUREGI_CONNECTOR_LABELS = ["없음", "하얀색", "앞 노트", "뒷 노트", "앞+뒤 노트"]
const SUREGI_CONNECTOR_INFO = [
	"노트 연결선을 표시하지 않습니다.",
	"노트 연결선을 하얀색으로 표시합니다.",
	"노트 연결선의 색깔이 앞 노트의 색을 따라갑니다. 앞 노트가 없는 경우 하얀색으로 표시합니다.",
	"노트 연결선의 색깔이 뒷 노트의 색을 따라갑니다. 뒷 노트가 없는 경우 하얀색으로 표시합니다.",
	"노트 연결선의 색깔이 앞 노트의 색에서 뒷 노트의 색으로 점차 변화합니다.",
]

var category_index: int = Category.Gameplay
var setting_index: int = 0

@export var unselected_category_texture: Texture2D
@export var selected_category_texture: Texture2D
@export var item_font: FontFile

@onready var information: Label = $SettingRect/CategoryLabels/Information

@onready var category_scrolls: Array = [
	$SettingRect/CategoryLabels/Gameplay,
	$SettingRect/CategoryLabels/Sound,
	$SettingRect/CategoryLabels/IngameDisplay,
	$SettingRect/CategoryLabels/Etc,
]
@onready var category_vboxes: Array = [
	$SettingRect/CategoryLabels/Gameplay/VBox,
	$SettingRect/CategoryLabels/Sound/VBox,
	$SettingRect/CategoryLabels/IngameDisplay/VBox,
	$SettingRect/CategoryLabels/Etc/VBox,
]
@onready var category_buttons: Array = [
	$SettingRect/GameplayButton,
	$SettingRect/SoundButton,
	$SettingRect/IngameDisplayButton,
	$SettingRect/EtcButton,
]

var item_specs: Dictionary = {}
var item_row_nodes: Dictionary = {}
var item_value_labels: Dictionary = {}

func _ready():
	InputManager.pressed_up.connect(_on_pressed_up)
	InputManager.pressed_down.connect(_on_pressed_down)
	InputManager.pressed_left.connect(_on_pressed_left)
	InputManager.pressed_right.connect(_on_pressed_right)
	InputManager.pressed_a.connect(_on_pressed_category_left)
	InputManager.pressed_d.connect(_on_pressed_category_right)

	_build_item_specs()
	_build_rows()

func _initialize():
	_load_setting_values()
	category_index = Category.Gameplay
	setting_index = 0
	_refresh_category_selection()
	_refresh_setting_selection()

#============================== Input =====================================

func _on_pressed_up():
	if is_visible_in_tree():
		var count = CATEGORY_ITEMS[category_index].size()
		if count > 0:
			setting_index = (setting_index - 1 + count) % count
			_refresh_setting_selection()

func _on_pressed_down():
	if is_visible_in_tree():
		var count = CATEGORY_ITEMS[category_index].size()
		if count > 0:
			setting_index = (setting_index + 1) % count
			_refresh_setting_selection()

func _on_pressed_left():
	if is_visible_in_tree():
		_apply_value_change(false)

func _on_pressed_right():
	if is_visible_in_tree():
		_apply_value_change(true)

func _on_pressed_category_left():
	if is_visible_in_tree():
		_change_category(-1)

func _on_pressed_category_right():
	if is_visible_in_tree():
		_change_category(1)

func _change_category(delta: int):
	var new_index = clampi(category_index + delta, 0, CATEGORY_ITEMS.size() - 1)
	if new_index == category_index:
		return
	category_index = new_index
	setting_index = 0
	_refresh_category_selection()
	_refresh_setting_selection()

#============================== Row 생성 (데이터 기반) ========================

# 항목이 늘어나도 CATEGORY_ITEMS/item_specs에만 추가하면 UI가 자동으로 생성됨
func _build_item_specs():
	item_specs = {
		SettingItem.Speed: {
			"name": "속도",
			"info": "노트 속도를 설정합니다.\n1.0~3.0 사이의 값을 권장합니다.",
			"type": "range", "min": 0.5, "max": 10.0, "step": 0.1,
			"get": func(): return PlayerManager.gameplay.speed,
			"set": func(v): PlayerManager.gameplay.speed = v,
			"format": func(v): return "%.1f" % v,
		},
		SettingItem.SoundOffset: {
			"name": "소리 오프셋",
			"info": "음악 싱크를 설정합니다.\nFast가 많다면 (+)방향, Late가 많다면 (-)방향으로 조절하세요.",
			"type": "range", "min": -1000.0, "max": 1000.0, "step": 1.0,
			"get": func(): return PlayerManager.audio.sound_offset,
			"set": func(v): PlayerManager.audio.sound_offset = v,
			"format": func(v): return str(int(v)),
		},
		SettingItem.JudgeOffset: {
			"name": "판정 오프셋",
			"info": "판정 싱크를 설정합니다.\nFast가 많다면 (+)방향, Late가 많다면 (-)방향으로 조절하세요.",
			"type": "range", "min": -1000.0, "max": 1000.0, "step": 1.0,
			"get": func(): return PlayerManager.gameplay.judge_offset,
			"set": func(v): PlayerManager.gameplay.judge_offset = v,
			"format": func(v): return str(int(v)),
		},
		SettingItem.Gamemode: {
			"name": "게임 모드",
			"info": func(): return GAMEMODE_INFO[[GameEnums.GAMEMODE.Normal_Character, GameEnums.GAMEMODE.Normal_Line, GameEnums.GAMEMODE.Suregi].find(PlayerManager.gameplay.gamemode)],
			"type": "enum",
			"values": [GameEnums.GAMEMODE.Normal_Character, GameEnums.GAMEMODE.Normal_Line, GameEnums.GAMEMODE.Suregi],
			"labels": GAMEMODE_LABELS,
			"get": func(): return PlayerManager.gameplay.gamemode,
			"set": func(v): PlayerManager.gameplay.gamemode = v,
		},
		SettingItem.MirrorMode: {
			"name": "미러 모드",
			"info": "게임모드가 TypeC일때는 노트 배치가 좌우반전, 그 외의 경우 상하반전이 됩니다.",
			"type": "enum",
			"values": [false, true],
			"labels": ON_OFF_LABELS,
			"get": func(): return PlayerManager.gameplay.mirror_mode,
			"set": func(v): PlayerManager.gameplay.mirror_mode = v,
		},
		SettingItem.TrackSkip: {
			"name": "트랙 스킵",
			"info": func(): return TRACK_SKIP_INFO[PlayerManager.gameplay.track_skip],
			"type": "enum",
			"values": [GameEnums.TRACK_SKIP.Off, GameEnums.TRACK_SKIP.FVPP, GameEnums.TRACK_SKIP.FV, GameEnums.TRACK_SKIP.FC, GameEnums.TRACK_SKIP.SSS, GameEnums.TRACK_SKIP.SS, GameEnums.TRACK_SKIP.S, GameEnums.TRACK_SKIP.BestScore],
			"labels": TRACK_SKIP_LABELS,
			"get": func(): return PlayerManager.gameplay.track_skip,
			"set": func(v): PlayerManager.gameplay.track_skip = v,
		},
		SettingItem.NewbieMode: {
			"name": "초보자 모드",
			"info": "일반 노트의 입력 색상을 구분하지 않고 모든 노트에 판정 보정을 적용합니다.\n점수는 90%로 감소하며 트랙 스킵은 비활성화됩니다. Vex에서는 사용할 수 없습니다.",
			"type": "enum", "values": [false, true], "labels": ON_OFF_LABELS,
			"get": func(): return PlayerManager.gameplay.newbie_mode,
			"set": func(v): PlayerManager.gameplay.newbie_mode = v,
		},
		SettingItem.MasterVolume: {
			"name": "마스터 볼륨",
			"info": "모든 소리의 볼륨을 설정합니다.",
			"type": "range", "min": 0.0, "max": 100.0, "step": 1.0,
			"get": func(): return PlayerManager.audio.master_volume,
			"set": func(v): PlayerManager.audio.set_volume(v),
			"format": func(v): return str(int(v)),
		},
		SettingItem.NoteSound: {
			"name": "노트 처리음",
			"info": func(): return NOTE_SOUND_INFO[PlayerManager.audio.note_sound],
			"type": "enum",
			"values": [GameEnums.NOTE_SOUND.Tap, GameEnums.NOTE_SOUND.Guide, GameEnums.NOTE_SOUND.Off],
			"labels": ["탭음", "가이드음", "OFF"],
			"get": func(): return PlayerManager.audio.note_sound,
			"set": func(v): PlayerManager.audio.note_sound = v,
		},
		SettingItem.GuideSoundOffset: {
			"name": "가이드음 오프셋",
			"info": "가이드음의 타이밍을 ms 단위로 설정합니다.\n(+)는 노트보다 빨리, (-)는 늦게 재생합니다.",
			"type": "range", "min": -1000.0, "max": 1000.0, "step": 1.0,
			"get": func(): return PlayerManager.audio.guide_sound_offset,
			"set": func(v): PlayerManager.audio.guide_sound_offset = v,
			"format": func(v): return str(int(v)),
		},
		SettingItem.JudgementSFX: {
			"name": "판정 효과음",
			"info": "선택한 판정 이하에서는 탭음 대신 판정 효과음을 재생합니다.",
			"type": "enum",
			"values": [GameEnums.JUDGEMENT_SFX.SparklicBelow, GameEnums.JUDGEMENT_SFX.WildBelow, GameEnums.JUDGEMENT_SFX.Miss, GameEnums.JUDGEMENT_SFX.Off],
			"labels": JUDGEMENT_SFX_LABELS,
			"get": func(): return PlayerManager.audio.judgement_sound_effect,
			"set": func(v): PlayerManager.audio.judgement_sound_effect = v,
		},
		SettingItem.ScoreDisplay: {
			"name": "점수 표시",
			"info": "스코어 표시 방식을 설정합니다.",
			"type": "enum",
			"values": [GameEnums.SCORE_DISPLAY.Increasing, GameEnums.SCORE_DISPLAY.Decreasing],
			"labels": ["Increase", "Decrease"],
			"get": func(): return PlayerManager.display.score_display,
			"set": func(v): PlayerManager.display.score_display = v,
		},
		SettingItem.VexatonicDisplay: {
			"name": "Vexatonic 표시",
			"info": "Vexatonic 판정 표시 방법을 설정합니다.",
			"type": "enum",
			"values": [GameEnums.JUDGEMENT_DISPLAY.All, GameEnums.JUDGEMENT_DISPLAY.JudgeOnly, GameEnums.JUDGEMENT_DISPLAY.FastSlowOnly, GameEnums.JUDGEMENT_DISPLAY.Off],
			"labels": JUDGEMENT_DISPLAY_LABELS,
			"get": func(): return PlayerManager.display.vexatonic_display,
			"set": func(v): PlayerManager.display.vexatonic_display = v,
		},
		SettingItem.SparklicDisplay: {
			"name": "Sparklic 표시",
			"info": "Sparklic 판정 표시 방법을 설정합니다.",
			"type": "enum",
			"values": [GameEnums.JUDGEMENT_DISPLAY.All, GameEnums.JUDGEMENT_DISPLAY.JudgeOnly, GameEnums.JUDGEMENT_DISPLAY.FastSlowOnly, GameEnums.JUDGEMENT_DISPLAY.Off],
			"labels": JUDGEMENT_DISPLAY_LABELS,
			"get": func(): return PlayerManager.display.sparklic_display,
			"set": func(v): PlayerManager.display.sparklic_display = v,
		},
		SettingItem.WildDisplay: {
			"name": "Wild 표시",
			"info": "Wild 판정 표시 방법을 설정합니다.",
			"type": "enum",
			"values": [GameEnums.JUDGEMENT_DISPLAY.All, GameEnums.JUDGEMENT_DISPLAY.JudgeOnly, GameEnums.JUDGEMENT_DISPLAY.FastSlowOnly, GameEnums.JUDGEMENT_DISPLAY.Off],
			"labels": JUDGEMENT_DISPLAY_LABELS,
			"get": func(): return PlayerManager.display.wild_display,
			"set": func(v): PlayerManager.display.wild_display = v,
		},
		SettingItem.ComboDisplay: {
			"name": "콤보 표시",
			"info": "콤보의 표시 여부를 설정합니다.",
			"type": "enum", "values": [false, true], "labels": ON_OFF_LABELS,
			"get": func(): return PlayerManager.display.combo_display,
			"set": func(v): PlayerManager.display.combo_display = v,
		},
		SettingItem.Cover1: {
			"name": "가리개",
			"info": "TypeC가 아닌 모드에서, 화면의 오른쪽에 가리개를 배치합니다.",
			"type": "range", "min": 0.0, "max": 10.0, "step": 1.0,
			"get": func(): return float(PlayerManager.display.cover1),
			"set": func(v): PlayerManager.display.cover1 = int(v),
			"format": func(v): return str(int(v)),
		},
		SettingItem.Cover2: {
			"name": "가리개 (TypeC)",
			"info": "TypeC 모드에서, 화면의 위쪽에 가리개를 배치합니다.",
			"type": "range", "min": 0.0, "max": 10.0, "step": 1.0,
			"get": func(): return float(PlayerManager.display.cover2),
			"set": func(v): PlayerManager.display.cover2 = int(v),
			"format": func(v): return str(int(v)),
		},
		SettingItem.SameTimeNoteLine: {
			"name": "동시 판정선",
			"info": "입력 시간이 같은 노트들을 하얀 줄로 연결합니다.",
			"type": "enum", "values": [false, true], "labels": ON_OFF_LABELS,
			"get": func(): return PlayerManager.display.same_time_note_line,
			"set": func(v): PlayerManager.display.same_time_note_line = v,
		},
		SettingItem.SuregiConnectorDisplay: {
			"name": "노트 연결선 (TypeC)",
			"info": func(): return SUREGI_CONNECTOR_INFO[PlayerManager.display.suregi_connector_display],
			"type": "enum",
			"values": [GameEnums.SUREGI_CONNECTOR_DISPLAY.Off, GameEnums.SUREGI_CONNECTOR_DISPLAY.White, GameEnums.SUREGI_CONNECTOR_DISPLAY.Previous, GameEnums.SUREGI_CONNECTOR_DISPLAY.Next, GameEnums.SUREGI_CONNECTOR_DISPLAY.Blend],
			"labels": SUREGI_CONNECTOR_LABELS,
			"get": func(): return PlayerManager.display.suregi_connector_display,
			"set": func(v): PlayerManager.display.suregi_connector_display = v,
		},
		SettingItem.NoteWidth: {
			"name": "노트 폭",
			"info": "노트의 폭을 설정합니다.\n주의: 너무 큰 값으로 설정할 시 일부 레벨에서 노트가 겹쳐서 보일 수 있습니다.",
			"type": "range", "min": -5.0, "max": 20.0, "step": 1.0,
			"get": func(): return float(PlayerManager.display.note_width),
			"set": func(v): PlayerManager.display.note_width = int(v),
			"format": func(v): return str(int(v)),
		},
		SettingItem.AlwaysShowTutorialPrompt: {
			"name": "튜토리얼 항상 표시",
			"info": "이미 튜토리얼을 플레이했더라도, 게임 시작 시 튜토리얼 플레이 여부를 묻는 대화를 항상 표시합니다.",
			"type": "enum", "values": [false, true], "labels": ON_OFF_LABELS,
			"get": func(): return PlayerManager.gameplay.always_show_tutorial_prompt,
			"set": func(v): PlayerManager.gameplay.always_show_tutorial_prompt = v,
		},
	}

func _build_rows():
	for category in range(CATEGORY_ITEMS.size()):
		for item in CATEGORY_ITEMS[category]:
			_build_row(category_vboxes[category], item)

func _build_row(parent: VBoxContainer, item):
	var row = HBoxContainer.new()
	row.custom_minimum_size = Vector2(0, ROW_HEIGHT)
	parent.add_child(row)

	var name_label = Label.new()
	name_label.text = item_specs[item]["name"]
	name_label.add_theme_color_override("font_color", Color(1, 1, 1, 1))
	name_label.add_theme_font_size_override("font_size", 40)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if item_font:
		name_label.add_theme_font_override("font", item_font)
	row.add_child(name_label)

	var value_label = Label.new()
	value_label.add_theme_font_size_override("font_size", 32)
	value_label.custom_minimum_size = Vector2(ROW_VALUE_WIDTH, 0)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if item_font:
		value_label.add_theme_font_override("font", item_font)
	row.add_child(value_label)

	item_row_nodes[item] = row
	item_value_labels[item] = value_label

#============================== 값 조회/변경 (제네릭) ==========================

func _get_item_text(item) -> String:
	var spec = item_specs[item]
	match spec["type"]:
		"range":
			return spec["format"].call(spec["get"].call())
		"enum":
			var idx = spec["values"].find(spec["get"].call())
			return spec["labels"][idx]
	return ""

func _get_item_info(item) -> String:
	var info = item_specs[item]["info"]
	if info is Callable:
		return info.call()
	return info

func _load_setting_values():
	for item in item_specs.keys():
		item_value_labels[item].text = _get_item_text(item)

func _apply_value_change(increase: bool):
	var items = CATEGORY_ITEMS[category_index]
	if items.is_empty():
		return
	var item = items[setting_index]
	var spec = item_specs[item]
	match spec["type"]:
		"range":
			var v = clampf(spec["get"].call() + (spec["step"] if increase else -spec["step"]), spec["min"], spec["max"])
			spec["set"].call(v)
		"enum":
			var values = spec["values"]
			var n = values.size()
			var idx = values.find(spec["get"].call())
			idx = (idx + (1 if increase else -1) + n) % n
			spec["set"].call(values[idx])
	item_value_labels[item].text = _get_item_text(item)
	information.text = _get_item_info(item)

#============================== 화면 갱신 =====================================

func _refresh_category_selection():
	for i in range(category_buttons.size()):
		category_buttons[i].texture = selected_category_texture if i == category_index else unselected_category_texture
	for i in range(category_scrolls.size()):
		category_scrolls[i].visible = i == category_index

func _refresh_setting_selection():
	var items = CATEGORY_ITEMS[category_index]
	for i in range(items.size()):
		var value_label: Label = item_value_labels[items[i]]
		value_label.add_theme_color_override("font_color", Color(1.0, 0.275, 0.133, 1.0) if i == setting_index else Color(1, 1, 1))
	if items.is_empty():
		information.text = ""
		return
	var current_item = items[setting_index]
	information.text = _get_item_info(current_item)
	var scroll: ScrollContainer = category_scrolls[category_index]
	scroll.ensure_control_visible(item_row_nodes[current_item])

func close_setting_by_button():
	close_setting.emit()
