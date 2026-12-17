extends TextureRect
class_name SongDataHolder

const PLAY_DATA_PATH = "user://play_data.cfg"

const RANK_NAMES = ["", "D", "C", "B", "A", "AA", "AAA", "S", "SS", "SSS", "V"]
const LAMP_NAMES = ["", "", "Full Combo", "Full Vexatonic"] # index: GameOver, None, FullCombo, FullVexatonic (IngameDataManager.ComboLamp)

@onready var scoreValue: Label = $ScoreValue
@onready var v_score_label: VScoreDisplay = $VScoreLabel
@onready var paintValue: Label = $PaintValue
@onready var rank: Label = $Rank
@onready var fcfvLamp: Label = $FCFVlamp
@onready var paintLamp: Label = $PaintLamp

func load_play_data(chart_dir: String):
	var s = "%s|%d" % [chart_dir, Setting.selected_difficulty]
	var cfg = ConfigFile.new()
	cfg.load(PLAY_DATA_PATH)

	var best_score = cfg.get_value(s, "best_score", 0)
	var best_v_score: int = cfg.get_value(s, "best_v_score", 0)
	var best_paint_ratio = cfg.get_value(s, "best_paint_ratio", 0.0)
	var combo_lamp = cfg.get_value(s, "combo_lamp", 0)
	var paint = cfg.get_value(s, "paint_lamp", false)
	var rank_val = cfg.get_value(s, "rank", 0)

	scoreValue.text = str(best_score)
	v_score_label.visible = best_v_score > 0
	if v_score_label.visible:
		v_score_label.set_score(best_v_score)
	paintValue.text = "100.0%" if paint else "%.1f%%" % (floor(best_paint_ratio * 1000.0) / 10.0)
	rank.text = RANK_NAMES[rank_val]
	fcfvLamp.text = LAMP_NAMES[combo_lamp]
	paintLamp.text = "Perfect Paint" if paint else ""
