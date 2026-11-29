extends Node
class_name IngameEffectManager

@export var hit_effect_scene: PackedScene
@onready var effects: Node2D = $Effects


func catch_judgement(judgement: int, note: Note, is_long_end: bool, fastslow: Note.Fastslow):
	pass
	var effect := hit_effect_scene.instantiate() as HitEffect
	effects.add_child(effect)

	#effect.global_position = hit_position

	var strength := 1.0

	match judgement:
		0:
			strength = 1.25
		1:
			strength = 1.0
		2:
			strength = 0.75
		_:
			return

	#effect.play(note_color, strength)
