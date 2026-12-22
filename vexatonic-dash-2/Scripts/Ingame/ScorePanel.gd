@tool
extends PanelContainer

const FACE := Color(0, 0, 0, 0.78)
const EDGE := Color(0.44, 0.44, 0.48, 0.92)
const PURPLE := Color("#b526ff")
const DEPTH := 6.0
const CUT := 38.0
const STRIP := 4.0

func _ready() -> void:
	resized.connect(queue_redraw)

func _draw() -> void:
	var w := size.x
	var h := size.y
	if w < 80.0 or h < 60.0:
		return

	var corner := Vector2(w, h - CUT)
	var foot := Vector2(w - CUT, h)
	var left := Vector2(0, h)
	var drop := Vector2.DOWN * DEPTH
	# Only the bottom and bevel have a visible side face.
	draw_colored_polygon(PackedVector2Array([
		left, foot, corner, corner + drop, foot + drop, left + drop
	]), EDGE)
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
		draw_polyline(outline, Color(PURPLE, 0.48 / width), width, true)
	draw_colored_polygon(points, PURPLE)
