@tool
extends EditorPlugin

const Shape := preload("res://Scripts/UI/PolygonControl.gd")

var _button: Button
var _shape: Shape
var _drag_index := -1
var _before := PackedVector2Array()
var _drag_offset := Vector2.ZERO


func _enter_tree() -> void:
	_button = Button.new()
	_button.text = "꼭짓점 편집"
	_button.toggle_mode = true
	_button.tooltip_text = "변 클릭: 추가  |  꼭짓점 드래그: 이동  |  우클릭: 삭제  |  Esc: 취소"
	_button.toggled.connect(_toggle_editing)
	add_control_to_container(CONTAINER_CANVAS_EDITOR_MENU, _button)
	_button.hide()


func _exit_tree() -> void:
	_edit(null)
	remove_control_from_container(CONTAINER_CANVAS_EDITOR_MENU, _button)
	_button.queue_free()


func _handles(object: Object) -> bool:
	return object is Shape


func _edit(object: Object) -> void:
	if object == _shape:
		return
	_cancel_drag()
	if is_instance_valid(_shape):
		_shape.draw.disconnect(update_overlays)
	_shape = object as Shape
	if _shape:
		_shape.draw.connect(update_overlays)
	update_overlays()


func _make_visible(visible: bool) -> void:
	_button.visible = visible
	if not visible:
		_button.button_pressed = false
		_edit(null)


func _toggle_editing(enabled: bool) -> void:
	if not enabled:
		_cancel_drag()
	update_overlays()


func _can_edit() -> bool:
	return _button.button_pressed and is_instance_valid(_shape) and _shape.is_visible_in_tree() \
			and _shape.size.x > 0 and _shape.size.y > 0 and not _shape.has_meta("_edit_lock_")


# 에디터의 확대/이동과 CanvasLayer, 부모 Control의 변환을 모두 반영한다.
func _canvas_transform() -> Transform2D:
	return _shape.get_viewport().global_canvas_transform * _shape.get_global_transform_with_canvas()


func _screen_points() -> PackedVector2Array:
	var transform := _canvas_transform()
	var result := PackedVector2Array()
	for point in _shape.points:
		result.append(transform * (point * _shape.size))
	return result


func _forward_canvas_draw_over_viewport(overlay: Control) -> void:
	if not _can_edit():
		return
	var vertices := _screen_points()
	var radius := 5.0 * EditorInterface.get_editor_scale()
	if vertices.size() >= 2:
		var outline := vertices.duplicate()
		outline.append(vertices[0])
		overlay.draw_polyline(outline, Color.DEEP_SKY_BLUE, 2.0, true)
	for i in vertices.size():
		var color := Color.GOLD if i == _drag_index else Color.WHITE
		overlay.draw_circle(vertices[i], radius + 1.5, Color.BLACK)
		overlay.draw_circle(vertices[i], radius, color)


func _forward_canvas_gui_input(event: InputEvent) -> bool:
	if not _can_edit():
		return false
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		if _drag_index >= 0:
			_cancel_drag()
		else:
			_button.button_pressed = false
		return true
	if event is InputEventMouseMotion and _drag_index >= 0:
		var transform := _canvas_transform()
		if is_zero_approx(transform.determinant()):
			return true
		var local: Vector2 = transform.affine_inverse() * (event.position + _drag_offset)
		var next := _shape.points.duplicate()
		next[_drag_index] = (local / _shape.size).clamp(Vector2.ZERO, Vector2.ONE)
		if Shape.is_valid_polygon(next):
			_shape.points = next
		return true
	if not event is InputEventMouseButton:
		return false
	if event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			return _pick(event.position, false)
		if _drag_index >= 0:
			var action := "꼭짓점 추가" if _shape.points.size() > _before.size() else "꼭짓점 이동"
			_drag_index = -1
			_commit(action, _before, _shape.points)
			return true
	if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		if _drag_index >= 0:
			_cancel_drag()
			return true
		return _pick(event.position, true)
	return false


func _pick(mouse: Vector2, remove: bool) -> bool:
	var vertices := _screen_points()
	var radius := 8.0 * EditorInterface.get_editor_scale()
	var index := -1
	for i in vertices.size():
		var distance := mouse.distance_to(vertices[i])
		if distance < radius:
			radius = distance
			index = i

	if remove:
		if index < 0:
			return false
		var next := _shape.points.duplicate()
		next.remove_at(index)
		if Shape.is_valid_polygon(next):
			_commit("꼭짓점 삭제", _shape.points, next)
		return true

	_before = _shape.points.duplicate()
	if index >= 0:
		_drag_index = index
		_drag_offset = vertices[index] - mouse
	else:
		# 마지막 점에서 첫 점으로 이어지는 변에도 삽입할 수 있다.
		var ratio := 0.0
		for i in vertices.size():
			var a := vertices[i]
			var b := vertices[(i + 1) % vertices.size()]
			var closest := Geometry2D.get_closest_point_to_segment(mouse, a, b)
			var distance := mouse.distance_to(closest)
			if distance < radius and not a.is_equal_approx(b):
				index = i
				radius = distance
				ratio = a.distance_to(closest) / a.distance_to(b)
		if index < 0:
			return false
		var next := _before.duplicate()
		next.insert(index + 1, _before[index].lerp(_before[(index + 1) % _before.size()], ratio))
		if not Shape.is_valid_polygon(next):
			return false
		_shape.points = next
		_drag_index = index + 1
		_drag_offset = Vector2.ZERO
	update_overlays()
	return true


func _cancel_drag() -> void:
	if _drag_index >= 0 and is_instance_valid(_shape):
		_shape.points = _before
	_drag_index = -1
	update_overlays()


func _commit(action: String, before: PackedVector2Array, after: PackedVector2Array) -> void:
	if before != after:
		var history := get_undo_redo()
		history.create_action(action)
		history.add_do_property(_shape, &"points", after)
		history.add_undo_property(_shape, &"points", before)
		history.commit_action()
	update_overlays()
