extends PlayerSection
class_name PlayerRecords

@export var by_chart: Dictionary[String, ChartRecord] = {}


static func key(chart_dir: String, difficulty: int) -> String:
	return "%s|%d" % [chart_dir, difficulty]


func find(chart_dir: String, difficulty: int) -> ChartRecord:
	return by_chart.get(key(chart_dir, difficulty))


func ensure(chart_dir: String, difficulty: int) -> ChartRecord:
	var id := key(chart_dir, difficulty)
	if not by_chart.has(id):
		by_chart[id] = ChartRecord.new()
	return by_chart[id]


func prepare() -> Error:
	var err := super.prepare()
	if err != OK:
		return err
	for entry in by_chart.values():
		if entry == null or entry.best_v_score < 0:
			return ERR_FILE_CORRUPT
		if entry.combo_lamp not in GameEnums.ComboLamp.values() or entry.rank not in GameEnums.Rank.values():
			return ERR_FILE_CORRUPT
	return OK
