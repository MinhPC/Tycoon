class_name GuideArrow
extends Control
## Mũi tên nhấp nháy chỉ xuống nút nên bấm.

var target: Control
var _time := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_time += delta
	visible = is_instance_valid(target)
	if visible:
		global_position = (target.global_position + Vector2(target.size.x / 2.0,
				-30.0 + sin(_time * 6.0) * 12.0))


func _draw() -> void:
	var points := PackedVector2Array([Vector2(-18, -60), Vector2(18, -60), Vector2(18, -22),
			Vector2(42, -22), Vector2(0, 22), Vector2(-42, -22), Vector2(-18, -22)])
	draw_colored_polygon(points, Color(1.0, 0.25, 0.2))
	points.append(points[0])
	draw_polyline(points, Color.WHITE, 6.0, true)
