class_name SalonSlot
extends Button
## Một chỗ đỗ trên bản đồ salon: trống, có xe, hoặc còn khoá (che sương).

enum Kind { EMPTY, CAR, LOCKED }

var kind: Kind = Kind.EMPTY
## Hiện bong bóng "$" trên xe đã có khách.
var has_offer := false
var _bubble_time := 0.0


static func create(slot_kind: Kind, slot_size: Vector2) -> SalonSlot:
	var slot := SalonSlot.new()
	slot.kind = slot_kind
	slot.custom_minimum_size = slot_size
	slot.focus_mode = Control.FOCUS_NONE
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		slot.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	return slot


static func with_car(car: CarInstance, paint: Color, slot_size: Vector2) -> SalonSlot:
	var slot := create(Kind.CAR, slot_size)
	var sprite := CarSprite.for_car(car, paint, slot_size * Vector2(0.84, 0.92))
	sprite.position = slot_size * Vector2(0.08, 0.04)
	slot.add_child(sprite)
	return slot


func _ready() -> void:
	set_process(has_offer)
	if has_offer:
		# Vẽ bong bóng ở node con để nằm trên xe.
		var bubble := Control.new()
		bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bubble.name = "Bubble"
		bubble.draw.connect(func() -> void: _draw_bubble(bubble))
		add_child(bubble)


func _process(delta: float) -> void:
	_bubble_time += delta
	var bubble: Control = get_node_or_null("Bubble")
	if bubble:
		bubble.position = Vector2(size.x / 2.0, 30.0 + sin(_bubble_time * 4.0) * 8.0)


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size).grow(-4)
	match kind:
		Kind.EMPTY:
			# Ô đỗ kẻ sơn, mở đầu phía dưới cho xe vào.
			var line := Color(1, 0.98, 0.9, 0.95)
			var corners := PackedVector2Array([Vector2(rect.position.x, rect.end.y), rect.position,
					Vector2(rect.end.x, rect.position.y), rect.end])
			draw_polyline(corners, Color(0, 0, 0, 0.18), 11.0)
			draw_polyline(corners, line, 7.0)
			draw_rect(Rect2(rect.position + Vector2(rect.size.x * 0.2, 16),
					Vector2(rect.size.x * 0.6, 12)), Color("#e3b62f"))
		Kind.LOCKED:
			var fog := Color(1, 1, 1, 0.34)
			for at: Vector2 in [Vector2(0.3, 0.3), Vector2(0.68, 0.38), Vector2(0.4, 0.6),
					Vector2(0.65, 0.7), Vector2(0.32, 0.8)]:
				for layer: float in [0.42, 0.34, 0.24]:
					draw_circle(at * size, size.x * layer, fog)


func _draw_bubble(bubble: Control) -> void:
	var gold := Color(1.0, 0.8, 0.1)
	var outline := Color(0.25, 0.12, 0.0)
	bubble.draw_colored_polygon(PackedVector2Array([
		Vector2(-20, 18), Vector2(20, 18), Vector2(0, 52)]), gold)
	bubble.draw_circle(Vector2.ZERO, 34, gold)
	bubble.draw_arc(Vector2.ZERO, 34, 0, TAU, 32, outline, 4.0, true)
	var font := ThemeDB.fallback_font
	bubble.draw_string_outline(font, Vector2(-14, 17), "$", HORIZONTAL_ALIGNMENT_LEFT, -1, 50,
			8, outline)
	bubble.draw_string(font, Vector2(-14, 17), "$", HORIZONTAL_ALIGNMENT_LEFT, -1, 50)
