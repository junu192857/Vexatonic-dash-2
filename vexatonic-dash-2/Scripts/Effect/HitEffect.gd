class_name HitEffect
extends Node2D

@export_category("Shape")
@export var flash_radius: float = 32.0
@export_range(0.0, 1.0, 0.01) var flash_alpha: float = 0.5

@export var ring_radius: float = 54.0
@export var ring_width: float = 2.5
@export_range(0.0, 1.0, 0.01) var ring_alpha: float = 0.55

@export_range(0.1, 1.0, 0.01) var inner_ring_ratio: float = 0.62
@export_range(0.0, 1.0, 0.01) var inner_ring_alpha: float = 0.35
@export var inner_ring_width: float = 3.0


@export_category("Glow")
@export var glow_width: float = 14.0
@export_range(0.0, 1.0, 0.01) var glow_alpha: float = 0.10
@export_range(1, 8, 1) var glow_layers: int = 4

@export_category("Animation")
@export var effect_duration: float = 0.24
@export var start_scale: float = 0.35
@export var end_scale: float = 1.25

@export_category("Particles")
@export var base_particle_count: int = 14

@onready var sparks: GPUParticles2D = $Sparks

var effect_color: Color = Color.WHITE
var effect_judgement_color: Color = Color.WHITE

func _ready() -> void:
	visible = false


func _draw() -> void:
	# inner circle(filled)
	draw_circle(
		Vector2.ZERO,
		flash_radius,
		Color(effect_color, flash_alpha)
	)

	# 넓고 희미한 선부터 차례대로 겹쳐서 발광을 표현한다.
	for layer in range(glow_layers, 0, -1):
		var ratio := float(layer) / float(glow_layers)
		var layer_width := ring_width + glow_width * ratio

		# 바깥쪽일수록 더 투명하게 만든다.
		var proximity := 1.0 - ratio
		var layer_alpha := glow_alpha * lerpf(0.25, 1.0, proximity)

		draw_arc(
			Vector2.ZERO,
			ring_radius,
			0.0,
			TAU,
			64,
			Color(effect_color, layer_alpha),
			layer_width,
			true
		)

	# outer ring
	draw_arc(
		Vector2.ZERO,
		ring_radius,
		0.0,
		TAU,
		64,
		Color(effect_color, ring_alpha),
		ring_width,
		true
	)
	
	# inner ring
	draw_arc(
		Vector2.ZERO,
		ring_radius * inner_ring_ratio,
		0.0,
		TAU,
		64,
		Color(effect_color, inner_ring_alpha),
		inner_ring_width,
		true
	)


func play(color: int, judgement: int, strength: float = 1.0) -> void:
	effect_color = GameColors.EFFECT_COLORS[color]
	effect_judgement_color = GameColors.JUDGEMENT_COLORS[judgement]
	visible = true
	modulate = Color.WHITE
	queue_redraw()

	var clamped_strength := maxf(strength, 0.1)
	sparks.amount = maxi(1, roundi(base_particle_count * clamped_strength))
	sparks.modulate = effect_color
	sparks.emitting = true
	sparks.restart()

	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(
		self,
		"scale",
		Vector2.ONE * end_scale * clamped_strength,
		effect_duration
	).from(Vector2.ONE * start_scale).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(
		self,
		"modulate:a",
		0.0,
		effect_duration * 0.75
	).set_delay(effect_duration * 0.25)

	var cleanup_delay := maxf(effect_duration, sparks.lifetime) + 0.06
	await get_tree().create_timer(cleanup_delay).timeout
	queue_free()
