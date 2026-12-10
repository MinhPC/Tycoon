class_name HudIcon
extends Control
## Icon placeholder tự vẽ (thay bằng sprite ở giai đoạn 2).

enum Kind { STAR, CASH, GEM, GEAR }

const OUTLINE := Color(0.2, 0.1, 0.0)

var kind: Kind = Kind.STAR


static func create(icon_kind: Kind, side: float = 60.0) -> HudIcon:
	var icon := HudIcon.new()
	icon.kind = icon_kind
	icon.custom_minimum_size = Vector2(side, side)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return icon


func _draw() -> void:
	var c := size / 2.0
	var r := minf(size.x, size.y) / 2.0 - 2.0
	match kind:
		Kind.STAR:
			var points := PackedVector2Array()
			for i in 10:
				var radius := r if i % 2 == 0 else r * 0.48
				points.append(c + Vector2.from_angle(-PI / 2.0 + i * PI / 5.0) * radius)
			_polygon(points, Color(1.0, 0.82, 0.15))
		Kind.CASH:
			for i in 3:
				var rect := Rect2(c.x - r, c.y - r * 0.2 - i * r * 0.28, r * 2.0, r * 0.9)
				draw_rect(rect, Color(0.3, 0.78, 0.35))
				draw_rect(rect, OUTLINE, false, 3.0)
			draw_circle(Vector2(c.x, c.y - r * 0.31), r * 0.25, Color(0.85, 1.0, 0.8))
		Kind.GEM:
			_polygon(PackedVector2Array([
				c + Vector2(-r * 0.55, -r * 0.7), c + Vector2(r * 0.55, -r * 0.7),
				c + Vector2(r, -r * 0.15), c + Vector2(0, r * 0.85), c + Vector2(-r, -r * 0.15),
			]), Color(0.25, 0.75, 1.0))
		Kind.GEAR:
			for i in 8:
				draw_circle(c + Vector2.from_angle(i * TAU / 8.0) * r * 0.75, r * 0.22, Color.WHITE)
			draw_circle(c, r * 0.72, Color.WHITE)
			draw_circle(c, r * 0.28, Color(0.2, 0.22, 0.3))


func _polygon(points: PackedVector2Array, color: Color) -> void:
	draw_colored_polygon(points, color)
	points.append(points[0])
	draw_polyline(points, OUTLINE, 3.0, true)
