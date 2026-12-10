class_name CarSprite
extends Control
## Xe placeholder nhìn từ trên xuống, tô theo màu sơn.

var color := Color.WHITE
var body_type := "sedan"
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
	sprite.body_type = Economy.model_of(car).body_type
	return sprite


func _draw() -> void:
	var w := size.x
	var h := size.y
	var paint := color.lerp(DULL, paint_wear * 0.7)
	# Hatchback ngắn hơn, đuôi cụt.
	var length := 0.86 if body_type == "hatch" else 0.97
	var top := (0.97 - length) * h / 2.0
	for x: float in [0.0, 0.82]:
		for y: float in [0.14, 0.66]:
			_box(Rect2(w * x, h * y, w * 0.18, h * 0.18), Color(0.13, 0.13, 0.15), w * 0.05, false)
	var corner := w * (0.16 if body_type in ["suv", "pickup"] else 0.28)
	_box(Rect2(w * 0.06, top, w * 0.88, h * length), paint, corner, true)
	# Gương chiếu hậu và đèn pha.
	for x: float in [0.0, 0.9]:
		_box(Rect2(w * x, h * 0.28, w * 0.1, h * 0.05), paint, w * 0.03, true)
	for x: float in [0.18, 0.64]:
		_box(Rect2(w * x, top + h * 0.03, w * 0.18, h * 0.035), Color(1.0, 0.96, 0.7), w * 0.04,
				false)
	var glass := Color(0.45, 0.7, 0.85)
	_box(Rect2(w * 0.18, h * 0.27, w * 0.64, h * 0.14), glass, w * 0.1, true)
	match body_type:
		"pickup":
			# Kính sau của cabin và thùng hàng.
			_box(Rect2(w * 0.2, h * 0.5, w * 0.6, h * 0.05), glass, w * 0.04, true)
			_box(Rect2(w * 0.16, h * 0.6, w * 0.68, h * 0.32), paint.darkened(0.45), w * 0.05,
					true)
		"suv":
			_box(Rect2(w * 0.2, h * 0.77, w * 0.6, h * 0.1), glass, w * 0.06, true)
			# Giá nóc.
			for x: float in [0.2, 0.75]:
				_box(Rect2(w * x, h * 0.45, w * 0.05, h * 0.28), paint.darkened(0.5), 2.0, false)
		"hatch":
			_box(Rect2(w * 0.2, h * 0.7, w * 0.6, h * 0.11), glass, w * 0.08, true)
		_:
			_box(Rect2(w * 0.2, h * 0.66, w * 0.6, h * 0.11), glass, w * 0.08, true)
			draw_line(Vector2(w * 0.2, h * 0.84), Vector2(w * 0.8, h * 0.84),
					paint.darkened(0.35), 3.0)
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
