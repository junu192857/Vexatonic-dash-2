extends MainMenuButton

@onready var _ready_glow: TextureRect = $ReadyGlow
@onready var _ready_animation: AnimationPlayer = $ReadyGlow/AnimationPlayer


func activate() -> void:
	if _ready_glow.visible:
		return
	_ready_glow.visible = true
	_ready_animation.play(&"shimmer")
	scale = Vector2.ONE


func deactivate() -> void:
	_ready_animation.stop()
	_ready_glow.visible = false
	scale = 0.75 * Vector2.ONE
