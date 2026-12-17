extends Resource
class_name ChartRecord

@export var best_score: int = 0
@export var best_v_score: int = 0
@export var best_judge: int = 0
@export var combo_lamp: int = 0
@export var paint_lamp: bool = false
@export var rank: int = 0
@export var best_paint_ratio: float = 0.0


func update_score(value: int) -> void:
	best_score = maxi(best_score, value)


func update_normal(v: int, judge: int, lamp: int, paint: bool,
		new_rank: int, ratio: float) -> void:
	best_v_score = maxi(best_v_score, v)
	best_judge = maxi(best_judge, judge)
	combo_lamp = maxi(combo_lamp, lamp)
	paint_lamp = paint_lamp or paint
	rank = maxi(rank, new_rank)
	best_paint_ratio = maxf(best_paint_ratio, ratio)
