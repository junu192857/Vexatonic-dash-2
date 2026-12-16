class_name Setting

# ================== 상수 ==============================

const UNPROCESSED_COLORS: Array[Color] = [Color(1.0, 0.426, 0.386, 1.0), Color(0.482, 0.443, 1.0, 1.0), Color(0.913, 0.909, 0.383, 1.0), Color(0.4, 1.0, 0.4)]
const PROCESSED_COLORS: Array[Color] = [Color(1.0, 0.0, 0.0, 1.0), Color(0.0, 0.0, 1.0, 1.0), Color(0.8, 0.6, 0.0, 1.0), Color(0.0, 1.0, 0.0, 1.0)]
const SELECTED_COLORS = [Color(1,0,1), Color(0,1,1), Color(1,1,0.7), Color(0,1,0.5)]
const MISSED_COLORS: Array[Color] = [Color(0.431, 0.309, 0.245, 1.0), Color(0.217, 0.216, 0.308, 1.0), Color(0.402, 0.394, 0.258, 1.0), Color(0.376, 0.391, 0.272, 1.0)]
const EFFECT_COLORS: Array[Color] = [Color(1,0,1), Color(0,1,1), Color(1,1,0.7), Color(0,1,0.5)]
const LINE_COLORS: Array[Color] = [Color(1.0, 0.0, 0.0, 1.0), Color(0.0, 0.0, 1.0, 1.0), Color(1.0, 0.867, 0.0, 1.0), Color(0.0, 1.0, 0.0, 1.0)]
const ADJUSTED_LINE_CONORS: Array[Color] = [Color(2.0, 0.0, 0.0, 1.0), Color(0.0, 0.0, 2.0, 1.0), Color(2.0, 1.734, 0.0, 1.0), Color(0.0,2.0, 0.0, 1.0)]

const JUDGEMENT_COLORS: Array[Color] = [Color(1.0, 0.0, 1.0, 1.0), Color(0.0, 1.0, 1.0, 1.0), Color(0.766, 0.354, 0.0, 1.0)]

static var PX_PER_MS = 0.5
#단노트의 좌우 길이
static var NOTE_WIDTH = 24
#Connector의 높이의 절반
static var HALF_CONNECTOR_HEIGHT = 25

#레인 중앙 기준 캐릭터의 발 위치
static var CHARACTER_POS_Y = -26

const DIFFICULTY_NAMES = ["Easy", "Hard", "Vex"]

static var EPSILON = 0.1

static var INFINITE = 99999999

static var EDITOR_LINE_WIDTH = 6.0

# ==================== 플레이어 상태 관련 ========================

static var speed = 2.0

enum SCORE_DISPLAY {Increasing, Decreasing}
enum GAMEMODE {Normal_Character, Normal_Line, Suregi}
enum TRACK_SKIP {Off, FVPP, FV, FC, SSS, SS, S, BestScore}
enum NOTE_SOUND {Tap, Guide, Off}
enum JUDGEMENT_SFX {SparklicBelow, WildBelow, Miss, Off}
enum JUDGEMENT_DISPLAY {FastSlowOnly, JudgeOnly, All, Off}
enum SUREGI_CONNECTOR_DISPLAY {Off, White, Previous, Next, Blend}

static var score_display = SCORE_DISPLAY.Decreasing
static var gamemode = GAMEMODE.Suregi
static var sound_offset: float = 0
static var judge_offset: float = -20
static var selected_difficulty: int = 1
static var tutorial_played = false
static var always_show_tutorial_prompt: bool = false

# ==================== 게임플레이 설정 =====================

static var mirror_mode: bool = false
static var track_skip: TRACK_SKIP = TRACK_SKIP.Off
static var newbie_mode: bool = false

# ==================== 사운드 설정 =====================

static var master_volume: float = 100.0:
	set(value):
		master_volume = clampf(value, 0.0, 100.0)
		# 0번 Master 버스에만 배율을 적용해 각 플레이어의 개별 볼륨을 유지한다.
		AudioServer.set_bus_mute(0, master_volume == 0.0)
		if master_volume > 0.0:
			AudioServer.set_bus_volume_db(0, linear_to_db(master_volume / 100.0))

static var note_sound: NOTE_SOUND = NOTE_SOUND.Tap
static var guide_sound_offset: float = 0.0
static var judgement_sound_effect: JUDGEMENT_SFX = JUDGEMENT_SFX.Off

# ==================== 인게임 표시 설정 =====================

static var vexatonic_display: JUDGEMENT_DISPLAY = JUDGEMENT_DISPLAY.All
static var sparklic_display: JUDGEMENT_DISPLAY = JUDGEMENT_DISPLAY.All
static var wild_display: JUDGEMENT_DISPLAY = JUDGEMENT_DISPLAY.All
static var combo_display: bool = true
static var cover1: int = 0
static var cover2: int = 0
static var same_time_note_line: bool = false
static var suregi_connector_display: SUREGI_CONNECTOR_DISPLAY = SUREGI_CONNECTOR_DISPLAY.Previous
static var note_width: int = 1

# ==================== 싱글톤 목적 변수 =====================

static var is_tutorial = false
static var selected_chart_dir: String = ""

# ==================== 관련 함수 ============================

const SETTINGS_PATH = "user://settings.cfg"
const SECTION = "player"

#Setting.save()를 호출해야 저장이 됨. 아직은 안 됨
static func save() -> void:
	var cfg = ConfigFile.new()
	cfg.set_value(SECTION, "speed", speed)
	cfg.set_value(SECTION, "score_display", score_display)
	cfg.set_value(SECTION, "gamemode", gamemode)
	cfg.set_value(SECTION, "sound_offset", sound_offset)
	cfg.set_value(SECTION, "judge_offset", judge_offset)
	cfg.set_value(SECTION, "selected_difficulty", selected_difficulty)
	cfg.set_value(SECTION, "tutorial_played", tutorial_played)
	cfg.set_value(SECTION, "mirror_mode", mirror_mode)
	cfg.set_value(SECTION, "track_skip", track_skip)
	cfg.set_value(SECTION, "newbie_mode", newbie_mode)
	cfg.set_value(SECTION, "master_volume", master_volume)
	cfg.set_value(SECTION, "note_sound", note_sound)
	cfg.set_value(SECTION, "guide_sound_offset", guide_sound_offset)
	cfg.set_value(SECTION, "judgement_sound_effect", judgement_sound_effect)
	cfg.set_value(SECTION, "vexatonic_display", vexatonic_display)
	cfg.set_value(SECTION, "sparklic_display", sparklic_display)
	cfg.set_value(SECTION, "wild_display", wild_display)
	cfg.set_value(SECTION, "combo_display", combo_display)
	cfg.set_value(SECTION, "cover1", cover1)
	cfg.set_value(SECTION, "cover2", cover2)
	cfg.set_value(SECTION, "same_time_note_line", same_time_note_line)
	cfg.set_value(SECTION, "suregi_connector_display", suregi_connector_display)
	cfg.set_value(SECTION, "always_show_tutorial_prompt", always_show_tutorial_prompt)
	cfg.set_value(SECTION, "note_width", note_width)
	cfg.save(SETTINGS_PATH)

static func _load_note_sound(cfg: ConfigFile) -> NOTE_SOUND:
	var mode = cfg.get_value(SECTION, "note_sound", -1)
	if mode in NOTE_SOUND.values():
		return mode
	# 이전 설정에서 두 소리를 모두 켰다면 탭음을 우선한다.
	if cfg.get_value(SECTION, "tap_sound", true):
		return NOTE_SOUND.Tap
	return NOTE_SOUND.Guide if cfg.get_value(SECTION, "guide_sound", true) else NOTE_SOUND.Off


static func load() -> void:
	var cfg = ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		master_volume = 100.0
		return
	speed         = cfg.get_value(SECTION, "speed",         1.0)
	score_display = cfg.get_value(SECTION, "score_display", SCORE_DISPLAY.Increasing)
	gamemode      = cfg.get_value(SECTION, "gamemode",      GAMEMODE.Normal_Character)
	sound_offset  = cfg.get_value(SECTION, "sound_offset",  0)
	judge_offset  = cfg.get_value(SECTION, "judge_offset",  0)
	selected_difficulty = cfg.get_value(SECTION, "selected_difficulty", 0)
	tutorial_played = cfg.get_value(SECTION, "tutorial_played", false)
	mirror_mode = cfg.get_value(SECTION, "mirror_mode", false)
	track_skip = cfg.get_value(SECTION, "track_skip", TRACK_SKIP.BestScore)
	newbie_mode = cfg.get_value(SECTION, "newbie_mode", false)
	master_volume = cfg.get_value(SECTION, "master_volume", 100.0)
	note_sound = _load_note_sound(cfg)
	guide_sound_offset = cfg.get_value(SECTION, "guide_sound_offset", 0.0)
	judgement_sound_effect = cfg.get_value(SECTION, "judgement_sound_effect", JUDGEMENT_SFX.Off)
	vexatonic_display = cfg.get_value(SECTION, "vexatonic_display", JUDGEMENT_DISPLAY.All)
	sparklic_display = cfg.get_value(SECTION, "sparklic_display", JUDGEMENT_DISPLAY.All)
	wild_display = cfg.get_value(SECTION, "wild_display", JUDGEMENT_DISPLAY.All)
	combo_display = cfg.get_value(SECTION, "combo_display", true)
	cover1 = cfg.get_value(SECTION, "cover1", 0)
	cover2 = cfg.get_value(SECTION, "cover2", 0)
	same_time_note_line = cfg.get_value(SECTION, "same_time_note_line", false)
	var connector_display = cfg.get_value(SECTION, "suregi_connector_display", SUREGI_CONNECTOR_DISPLAY.Previous)
	suregi_connector_display = connector_display if connector_display in SUREGI_CONNECTOR_DISPLAY.values() else SUREGI_CONNECTOR_DISPLAY.Previous
	always_show_tutorial_prompt = cfg.get_value(SECTION, "always_show_tutorial_prompt", false)
	note_width = cfg.get_value(SECTION, "note_width", 1)

# Vex 및 실제 튜토리얼에서는 초보자 모드 설정을 적용하지 않는다.
static func is_newbie_mode_active() -> bool:
	return newbie_mode and not is_tutorial and selected_difficulty in [0, 1]


static func change_difficulty():
	selected_difficulty = (selected_difficulty + 1) % 3

# mirror_mode가 켜져 있으면 y좌표(또는 y 방향 변화량)를 반전. 렌더링 전용 - 채보 데이터 자체는 건드리지 않음
static func mirror_y(y: float) -> float:
	return -y if mirror_mode else y

# note_width 설정값에 따른 Note/Connector의 y scale
static func note_width_scale() -> float:
	return 0.9 + note_width * 0.1
