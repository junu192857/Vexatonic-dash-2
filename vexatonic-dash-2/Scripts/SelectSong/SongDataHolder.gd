extends TextureRect
class_name SongDataHolder

const RANK_NAMES = ["", "D", "C", "B", "A", "AA", "AAA", "S", "SS", "SSS", "V"]
const LAMP_NAMES = ["", "", "Full Combo", "Full Vexatonic"] # index: GameOver, None, FullCombo, FullVexatonic (GameEnums.ComboLamp)

@onready var scoreValue: Label = $ScoreValue
@onready var v_score_label: VScoreDisplay = $VScoreLabel
@onready var paintValue: Label = $PaintValue
@onready var rank: Label = $Rank
@onready var fcfvLamp: Label = $FCFVlamp
@onready var paintLamp: Label = $PaintLamp

func load_play_data(chart_dir: String):
	var record := PlayerManager.records.find(chart_dir, PlayerManager.gameplay.selected_difficulty)
	if record == null:
		record = ChartRecord.new() # 표시 전용. 기록 목록에는 넣지 않는다.
	var best_score := record.best_score
	var best_v_score := record.best_v_score
	var best_paint_ratio := record.best_paint_ratio
	var combo_lamp := record.combo_lamp
	var paint := record.paint_lamp
	var rank_val := record.rank

	scoreValue.text = str(best_score)
	v_score_label.visible = best_v_score > 0
	if v_score_label.visible:
		v_score_label.set_score(best_v_score)
	paintValue.text = "100.0%" if paint else "%.1f%%" % (floor(best_paint_ratio * 1000.0) / 10.0)
	rank.text = RANK_NAMES[rank_val]
	fcfvLamp.text = LAMP_NAMES[combo_lamp]
	paintLamp.text = "Perfect Paint" if paint else ""
