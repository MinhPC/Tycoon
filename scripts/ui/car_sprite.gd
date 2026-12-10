class_name CarSprite
extends Control
## Xe placeholder nhìn từ trên xuống, tô theo màu sơn.

var color := Color.WHITE


static func create(paint: Color, car_size: Vector2) -> CarSprite:
	var sprite := CarSprite.new()
	sprite.color = paint
	sprite.custom_minimum_size = car_size
	sprite.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return sprite


func _draw() -> void:
	var w := size.x
	var h := size.y
	_box(Rect2(w * 0.08, h * 0.04, w * 0.84, h * 0.96), Color(0, 0, 0, 0.2), w * 0.3, false)
	for x: float in [0.0, 0.82]:
		for y: float in [0.14, 0.66]:
			_box(Rect2(w * x, h * y, w * 0.18, h * 0.18), Color(0.13, 0.13, 0.15), w * 0.05, false)
	_box(Rect2(w * 0.06, 0, w * 0.88, h * 0.97), color, w * 0.28, true)
	var glass := Color(0.45, 0.7, 0.85)
	_box(Rect2(w * 0.18, h * 0.27, w * 0.64, h * 0.15), glass, w * 0.1, true)
	_box(Rect2(w * 0.2, h * 0.68, w * 0.6, h * 0.11), glass, w * 0.08, true)


func _box(rect: Rect2, fill: Color, radius: float, outline: bool) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.set_corner_radius_all(int(radius))
	if outline:
		style.set_border_width_all(4)
		style.border_color = Color(0.2, 0.1, 0.0)
	draw_style_box(style, rect)
