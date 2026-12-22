@tool
extends PanelContainer

const FACE := Color(0, 0, 0, 0.78)
const EDGE := Color(0.44, 0.44, 0.48, 0.92)
const STOP_FACE := Color(0.25, 0.135, 0.145, 0.88)
const STOP_EDGE := Color(0.39, 0.20, 0.21, 0.92)
const STOP_FILL := Color(0.33, 0.017, 0.037, 1.0)
const STOP_GLOW := Color(0.51, 0.01, 0.027, 0.094)
const STOP_GLOW_SIZE := 6
const DEPTH := 6.0
const CUT := 38.0
const STRIP := 4.0

var strip_color: Color = GameConstants.DIFFICULTY_TINTS[2]

@onready var score_holder: VBoxContainer = $Content/ScoreTextHolder
@onready var forced_stop_section: Control = $Content/ForcedStopSection

func _ready() -> void:
	if not Engine.is_editor_hint():
		strip_color = GameConstants.DIFFICULTY_TINTS[GameSession.difficulty]
	resized.connect(queue_redraw)
	forced_stop_section.visibility_changed.connect(queue_redraw)
	forced_stop_section.draw.connect(_draw_stop_section)
	forced_stop_section.queue_redraw()
	score_holder.minimum_size_changed.connect(_align_stop_section)
	_align_stop_section()

func _draw_stop_section() -> void:
	# Nested axis-aligned rectangles keep the glow square all the way to its outer edge.
	var rect := Rect2(Vector2.ZERO, forced_stop_section.size)
	for spread in range(STOP_GLOW_SIZE, 0, -1):
		forced_stop_section.draw_rect(rect.grow(spread), STOP_GLOW)
	forced_stop_section.draw_rect(rect, STOP_FILL)

func _align_stop_section() -> void:
	# Both children shrink to the center of Content, so equal widths align their left edges.
	forced_stop_section.custom_minimum_size.x = score_holder.get_combined_minimum_size().x

func _draw() -> void:
	var w := size.x
	var h := size.y
	if w < 80.0 or h < 60.0:
		return

	var corner := Vector2(w, h - CUT)
	var foot := Vector2(w - CUT, h)
	var left := Vector2(0, h)
	var drop := Vector2.DOWN * DEPTH
	var show_stop := forced_stop_section.visible
	# Only the bottom and bevel have a visible side face.
	draw_colored_polygon(PackedVector2Array([
		left, foot, corner, corner + drop, foot + drop, left + drop
	]), STOP_EDGE if show_stop else EDGE)

	if show_stop:
		# Keep the score area black and match the bevel to the vertical gradient.
		var fade_y := h * 0.45
		var bevel_color := FACE.lerp(STOP_FACE, (corner.y - fade_y) / (h - fade_y))
		draw_rect(Rect2(0, 0, w, fade_y), FACE)
		draw_polygon(PackedVector2Array([
			Vector2(0, fade_y), Vector2(w, fade_y), corner, foot, left
		]), PackedColorArray([FACE, FACE, bevel_color, STOP_FACE, STOP_FACE]))
	else:
		draw_colored_polygon(PackedVector2Array([
			Vector2.ZERO, Vector2(w, 0), corner, foot, left
		]), FACE)

	# The panel extends 8 px past the left screen edge.
	var origin := Vector2(21, 11)
	var top := w - origin.x - 18.0
	var side := h - origin.y - 12.0
	_strip(origin, Vector2.RIGHT, 0.0, top * 0.35, true)
	_strip(origin, Vector2.RIGHT, top * 0.39, top * 0.49)
	_strip(origin, Vector2.RIGHT, top * 0.53, top * 0.77)
	_strip(origin, Vector2.RIGHT, top * 0.81, top)
	_strip(origin, Vector2.DOWN, STRIP, side * 0.49, true)
	_strip(origin, Vector2.DOWN, side * 0.56, side * 0.66)
	_strip(origin, Vector2.DOWN, side * 0.73, side)

func _strip(origin: Vector2, axis: Vector2, start: float, end: float, square_start := false) -> void:
	var across := Vector2(axis.y, axis.x) * STRIP
	var a := origin + axis * start
	var b := origin + axis * end
	var slant := axis * STRIP * 0.75
	var points := PackedVector2Array([
		a if square_start else a + slant, b, b + across - slant, a + across
	])
	# Local glow stays visible even without viewport bloom.
	var outline := points.duplicate()
	outline.append(points[0])
	for width in [12.0, 8.0, 4.0]:
		draw_polyline(outline, Color(strip_color, 0.48 / width), width, true)
	draw_colored_polygon(points, strip_color)
