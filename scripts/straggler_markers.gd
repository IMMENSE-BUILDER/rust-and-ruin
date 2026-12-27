extends Control
## Points to the last enemies of a wave when they are outside the camera view.

const EDGE_MARGIN := 46.0
const ARROW_COLOR := Color(1.0, 0.42, 0.24, 0.95)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if GameState.phase != GameState.Phase.PLAYING:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	if size.x <= EDGE_MARGIN * 2.0 or size.y <= EDGE_MARGIN * 2.0:
		return
	var bounds := Rect2(Vector2.ZERO, size).grow(-EDGE_MARGIN)
	var center := size * 0.5
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not enemy.get("is_hunting"):
			continue
		var world_pos: Vector3 = (enemy as Node3D).global_position + Vector3(0.0, 0.9, 0.0)
		var pos := cam.unproject_position(world_pos)
		var behind := cam.is_position_behind(world_pos)
		if not behind and bounds.has_point(pos):
			continue
		var dir := (pos - center) * (-1.0 if behind else 1.0)
		if dir.length_squared() < 1.0:
			continue
		dir = dir.normalized()
		var reach := minf(bounds.size.x * 0.5 / maxf(0.001, absf(dir.x)), bounds.size.y * 0.5 / maxf(0.001, absf(dir.y)))
		var tip := center + dir * reach
		var side := dir.orthogonal() * 11.0
		var arrow := PackedVector2Array([tip, tip - dir * 24.0 + side, tip - dir * 24.0 - side])
		draw_colored_polygon(arrow, ARROW_COLOR)
		arrow.append(arrow[0])
		draw_polyline(arrow, Color.BLACK, 2.5, true)
