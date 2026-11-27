class_name HitRing
extends Node2D

@export var radius: float = 42.0
@export var width: float = 5.0
@export var ring_color: Color = Color.WHITE

func _draw() -> void:
	draw_arc(
		Vector2.ZERO,
		radius,
		0.0,
		TAU,
		64,
		ring_color,
		width,
		true
	)

func set_color(value: Color) -> void:
	ring_color = value
	queue_redraw()
