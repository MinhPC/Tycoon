class_name CarSprite
extends Control
## Xe placeholder nhìn từ trên xuống, tô theo màu sơn.

var color := Color.WHITE
## 0 = mới tinh, 1 = nát: sơn xỉn và thân xe trầy.
var paint_wear := 0.0
var body_wear := 0.0

const DULL := Color(0.45, 0.38, 0.3)
## Vị trí vết bẩn/trầy theo tỉ lệ thân xe.
const SCUFFS: Array[Vector2] = [
	Vector2(0.28, 0.12), Vector2(0.68, 0.55), Vector2(0.3, 0.88), Vector2(0.72, 0.2),
	Vector2(0.22, 0.5), Vector2(0.62, 0.9), Vector2(0.5, 0.58), Vector2(0.78, 0.76),
]


static func create(paint: Color, car_size: Vector2) -> CarSprite:
	var sprite := CarSprite.new()
	sprite.color = paint
	sprite.custom_minimum_size = car_size
	sprite.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return sprite


## Xe với màu sơn và độ cũ theo chỉ số của nó.
static func for_car(car: CarInstance, paint: Color, car_size: Vector2) -> CarSprite:
	var sprite := create(paint, car_size)
	sprite.paint_wear = 1.0 - car.paint
	sprite.body_wear = 1.0 - car.body
	return sprite


func _draw() -> void:
	var w := size.x
	var h := size.y
	_box(Rect2(w * 0.08, h * 0.04, w * 0.84, h * 0.96), Color(0, 0, 0, 0.2), w * 0.3, false)
	for x: float in [0.0, 0.82]:
		for y: float in [0.14, 0.66]:
			_box(Rect2(w * x, h * y, w * 0.18, h * 0.18), Color(0.13, 0.13, 0.15), w * 0.05, false)
	_box(Rect2(w * 0.06, 0, w * 0.88, h * 0.97), color.lerp(DULL, paint_wear * 0.7), w * 0.28, true)
	var glass := Color(0.45, 0.7, 0.85)
	_box(Rect2(w * 0.18, h * 0.27, w * 0.64, h * 0.15), glass, w * 0.1, true)
	_box(Rect2(w * 0.2, h * 0.68, w * 0.6, h * 0.11), glass, w * 0.08, true)
	for i in roundi(body_wear * SCUFFS.size()):
		var at := SCUFFS[i] * size
		draw_circle(at, w * 0.07, Color(0.35, 0.22, 0.1, 0.65))
		draw_line(at, at + Vector2(w * 0.16, h * 0.05), Color(0.2, 0.1, 0.0, 0.8), 3.0)


func _box(rect: Rect2, fill: Color, radius: float, outline: bool) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.set_corner_radius_all(int(radius))
	if outline:
		style.set_border_width_all(4)
		style.border_color = Color(0.2, 0.1, 0.0)
	draw_style_box(style, rect)
