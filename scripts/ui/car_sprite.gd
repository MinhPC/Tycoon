class_name CarSprite
extends Control
## Xe nhìn từ trên xuống, vẽ bằng code, đầu xe hướng lên.
## Toạ độ vẽ: x = tỉ lệ nửa bề rộng thân xe (-1..1), y = 0 (đầu xe) .. 1 (đuôi xe).

var color := Color.WHITE
var body_type := "sedan"
## Kích thước thật và chi tiết riêng của mẫu xe (khoá "shape" trong cars.json).
var shape := {}
## 0 = mới tinh, 1 = nát: sơn xỉn và thân xe trầy.
var paint_wear := 0.0
var body_wear := 0.0
## Lớp bụi bùn của xe chưa rửa (0..1).
var dirt := 0.0
## Xe đã đánh bóng: sơn đỡ xỉn và có vệt phản chiếu.
var polished := false

const DULL := Color(0.45, 0.38, 0.3)
const OUTLINE := Color(0.1, 0.07, 0.06)
const GLASS := Color(0.13, 0.2, 0.27)
const CHROME := Color(0.82, 0.84, 0.87)
## Xe dài/rộng nhất (Ranger) lấp gần hết khung, xe khác nhỏ hơn theo tỉ lệ.
const MAX_LENGTH_MM := 5362.0
const MAX_WIDTH_MM := 1918.0
## Khung vẽ: dài / rộng.
const BOX_RATIO := 2.1

## Đường bao nửa thân xe.
const ROUND_BODY: Array[Vector2] = [
	Vector2(0.0, 0.0), Vector2(0.5, 0.008), Vector2(0.8, 0.036), Vector2(0.94, 0.1),
	Vector2(0.98, 0.2), Vector2(0.92, 0.36), Vector2(0.92, 0.6), Vector2(1.0, 0.76),
	Vector2(0.95, 0.91), Vector2(0.82, 0.972), Vector2(0.5, 0.994), Vector2(0.0, 1.0),
]
const BOXY_BODY: Array[Vector2] = [
	Vector2(0.0, 0.0), Vector2(0.62, 0.006), Vector2(0.89, 0.028), Vector2(0.98, 0.09),
	Vector2(1.0, 0.2), Vector2(0.95, 0.36), Vector2(0.95, 0.62), Vector2(1.0, 0.77),
	Vector2(0.98, 0.93), Vector2(0.9, 0.985), Vector2(0.55, 0.998), Vector2(0.0, 1.0),
]
## Chân kính lái, đầu nóc, cuối nóc, chân kính sau.
const CABINS := {
	"hatch": [0.27, 0.42, 0.82, 0.93],
	"sedan": [0.29, 0.43, 0.67, 0.8],
	"suv": [0.28, 0.41, 0.85, 0.94],
	"mpv": [0.21, 0.37, 0.87, 0.95],
	"pickup": [0.25, 0.36, 0.52, 0.57],
}
## Vị trí vết trầy/rỉ theo toạ độ vẽ.
const SCUFFS: Array[Vector2] = [
	Vector2(-0.55, 0.12), Vector2(0.75, 0.55), Vector2(-0.6, 0.89), Vector2(0.5, 0.2),
	Vector2(-0.82, 0.5), Vector2(0.3, 0.92), Vector2(0.15, 0.58), Vector2(0.7, 0.75),
]

var _center := 0.0
var _top := 0.0
var _half := 0.0
var _length := 0.0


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
	var model: CarModel = Economy.model_of(car)
	# Xe của salon luôn được rửa, đánh bóng; xe ngoài chợ còn lấm bẩn.
	var owned := car.state != CarInstance.State.IN_MARKET
	sprite.polished = owned
	sprite.dirt = 0.0 if owned else 1.0
	sprite.body_type = model.body_type
	sprite.shape = model.shape
	return sprite


func _draw() -> void:
	_layout()
	var paint := color.lerp(DULL, paint_wear * (0.35 if polished else 0.7))
	var boxy := body_type in ["suv", "mpv", "pickup"]
	var half_outline := _smooth(BOXY_BODY if boxy else ROUND_BODY)
	var silhouette := _mirrored(half_outline)
	var cabin: Array = CABINS.get(body_type, CABINS["sedan"])

	_draw_shadow(silhouette)
	_draw_wheels()
	_draw_shell(half_outline, paint)
	_draw_outline(silhouette, 1.0)
	_draw_hood(paint, cabin[0])
	_draw_front(paint)
	if body_type == "pickup":
		_draw_bed(paint, cabin[3])
	_draw_cabin(paint, cabin)
	if body_type == "sedan":
		# Nắp cốp.
		_line([Vector2(-0.74, 0.83), Vector2(-0.68, 0.93), Vector2(0.0, 0.945),
				Vector2(0.68, 0.93), Vector2(0.74, 0.83)], paint.darkened(0.35), 0.7)
	_draw_mirrors(paint, cabin[0])
	_draw_tail_lights()
	_draw_wear()
	if dirt > 0.0:
		_draw_dirt(silhouette)
	if polished:
		_draw_gloss(cabin)


## Vị trí trên thân xe theo toạ độ vẽ, trong hệ toạ độ của control (chưa xoay).
func point_at(point: Vector2) -> Vector2:
	_layout()
	return _p(point)


## Giữ đúng tỉ lệ xe dù khung chứa rộng hay hẹp.
func _layout() -> void:
	var box_width := minf(size.x, size.y / BOX_RATIO)
	var length_mm := float(shape.get("length", 4500))
	var width_mm := float(shape.get("width", 1750))
	# Nén chênh lệch chiều dài để xe nhỏ không bị bé quá.
	_length = box_width * BOX_RATIO * 0.98 * (0.45 + 0.55 * length_mm / MAX_LENGTH_MM)
	_half = box_width * 0.43 * width_mm / MAX_WIDTH_MM
	_center = size.x / 2.0
	_top = (size.y - _length) / 2.0


func _p(point: Vector2) -> Vector2:
	return Vector2(_center + point.x * _half, _top + point.y * _length)


func _points(list: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for point: Vector2 in list:
		out.append(_p(point))
	return out


## Nội suy Catmull-Rom cho đường bao mượt.
func _smooth(controls: Array[Vector2]) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var last := controls.size() - 1
	for i in last:
		var before := controls[i - 1] if i > 0 else controls[i] * Vector2(-1, 1)
		var after := controls[i + 2] if i + 2 <= last else controls[last] * Vector2(-1, 1)
		if i == 0:
			before = controls[1] * Vector2(-1, 1)
		if i + 2 > last:
			after = controls[last - 1] * Vector2(-1, 1)
		for step in 4:
			out.append(controls[i].cubic_interpolate(controls[i + 1], before, after, step / 4.0))
	out.append(controls[last])
	return out


## Ghép nửa phải và nửa trái (bỏ hai điểm nằm trên trục).
func _mirrored(half_outline: Array) -> PackedVector2Array:
	var points := half_outline.duplicate()
	for i in range(half_outline.size() - 2, 0, -1):
		points.append(half_outline[i] * Vector2(-1, 1))
	return _points(points)


func _fill(list: Array, fill: Color) -> void:
	draw_colored_polygon(_points(list), fill)


func _line(list: Array, line_color: Color, width: float) -> void:
	draw_polyline(_points(list), line_color, maxf(1.0, _half * 0.045 * width), true)


func _draw_outline(points: PackedVector2Array, width: float) -> void:
	var closed := points.duplicate()
	closed.append(points[0])
	draw_polyline(closed, OUTLINE, maxf(1.0, _half * 0.05 * width), true)


func _draw_shadow(silhouette: PackedVector2Array) -> void:
	var center := Vector2(_center, _top + _length / 2.0)
	for layer: float in [1.13, 1.07, 1.02]:
		var shadow := PackedVector2Array()
		for point in silhouette:
			shadow.append(center + (point - center) * Vector2(layer, 1.0 + (layer - 1.0) * 0.35)
					+ Vector2(_half * 0.14, _half * 0.18))
		draw_colored_polygon(shadow, Color(0, 0, 0, 0.1))


func _draw_wheels() -> void:
	var tire := StyleBoxFlat.new()
	tire.bg_color = Color(0.07, 0.07, 0.08)
	tire.set_corner_radius_all(int(_half * 0.14))
	for side: float in [-1.0, 1.0]:
		for axle: float in [0.19, 0.78]:
			var at := _p(Vector2(side * 0.92, axle))
			var wheel := Vector2(_half * 0.32, _length * 0.155)
			draw_style_box(tire, Rect2(at - wheel / 2.0, wheel))


## Thân xe: chia dải dọc, mỗi dải một sắc độ để ra khối cong, sáng từ bên trái.
func _draw_shell(half_outline: Array[Vector2], paint: Color) -> void:
	const COLUMNS: Array[float] = [-1.0, -0.84, -0.46, -0.12, 0.2, 0.62, 0.86, 1.0]
	const SHADES: Array[float] = [-0.34, -0.02, 0.3, 0.08, 0.02, -0.08, -0.22, -0.46]
	var tones: Array[Color] = []
	for shade in SHADES:
		tones.append(paint.lightened(shade) if shade >= 0.0 else paint.darkened(-shade))
	for row in half_outline.size() - 1:
		var a := half_outline[row]
		var b := half_outline[row + 1]
		for i in COLUMNS.size() - 1:
			draw_primitive(_points([
					Vector2(a.x * COLUMNS[i], a.y), Vector2(a.x * COLUMNS[i + 1], a.y),
					Vector2(b.x * COLUMNS[i + 1], b.y), Vector2(b.x * COLUMNS[i], b.y)]),
					PackedColorArray([tones[i], tones[i + 1], tones[i + 1], tones[i]]),
					PackedVector2Array())


## Gân nắp ca-pô.
func _draw_hood(paint: Color, windshield: float) -> void:
	for side: float in [-1.0, 1.0]:
		_line([Vector2(side * 0.68, windshield - 0.01), Vector2(side * 0.58, 0.13),
				Vector2(side * 0.36, 0.05)], paint.darkened(0.32), 0.8)
		_line([Vector2(side * 0.63, windshield - 0.012), Vector2(side * 0.53, 0.13),
				Vector2(side * 0.33, 0.056)], Color(1, 1, 1, 0.3), 0.6)


## Lưới tản nhiệt và đèn pha.
func _draw_front(paint: Color) -> void:
	match str(shape.get("grille", "wide")):
		"ev":
			# Xe điện: đầu kín, một dải đèn chạy ngang.
			_line([Vector2(-0.66, 0.036), Vector2(0.0, 0.016), Vector2(0.66, 0.036)],
					Color(0.9, 0.97, 1.0), 1.3)
		"kidney":
			for side: float in [-1.0, 1.0]:
				var kidney := [Vector2(side * 0.04, 0.012), Vector2(side * 0.3, 0.016),
						Vector2(side * 0.28, 0.036), Vector2(side * 0.06, 0.036)]
				_fill(kidney, OUTLINE)
				_draw_outline(_points(kidney), 0.5)
				_line([kidney[0], kidney[1]], CHROME, 0.8)
		_:
			_fill([Vector2(-0.38, 0.012), Vector2(0.38, 0.012), Vector2(0.28, 0.038),
					Vector2(-0.28, 0.038)], OUTLINE)
			_line([Vector2(-0.34, 0.022), Vector2(0.34, 0.022)], CHROME, 0.7)
	for side: float in [-1.0, 1.0]:
		var lamp := [Vector2(side * 0.43, 0.027), Vector2(side * 0.73, 0.038),
				Vector2(side * 0.86, 0.09), Vector2(side * 0.7, 0.08), Vector2(side * 0.46, 0.05)]
		_fill(lamp, Color(0.86, 0.93, 1.0).lerp(Color(0.85, 0.75, 0.45), paint_wear))
		_draw_outline(_points(lamp), 0.55)
		draw_circle(_p(Vector2(side * 0.66, 0.053)), _half * 0.055, Color.WHITE)
		_line([Vector2(side * 0.47, 0.056), Vector2(side * 0.82, 0.1)], paint.darkened(0.3), 0.6)


## Kính lái, kính hông, kính sau, nóc và các cột kính.
func _draw_cabin(paint: Color, cabin: Array) -> void:
	var windshield: float = cabin[0]
	var roof_start: float = cabin[1]
	var roof_end: float = cabin[2]
	var rear: float = cabin[3]
	var glass := _mirrored([
		Vector2(0.0, windshield - 0.025), Vector2(0.46, windshield - 0.014),
		Vector2(0.72, windshield + 0.006), Vector2(0.82, windshield + 0.05),
		Vector2(0.83, roof_end), Vector2(0.72, rear - 0.008), Vector2(0.4, rear + 0.008),
		Vector2(0.0, rear + 0.012),
	])
	draw_colored_polygon(glass, GLASS)
	_draw_outline(glass, 0.8)
	# Vệt phản chiếu trên kính lái.
	_fill([Vector2(-0.58, windshield + 0.012), Vector2(-0.3, windshield - 0.004),
			Vector2(-0.5, roof_start - 0.012), Vector2(-0.64, roof_start - 0.008)],
			Color(0.75, 0.9, 1.0, 0.35))

	var roof := _mirrored([
		Vector2(0.0, roof_start - 0.016), Vector2(0.45, roof_start - 0.008),
		Vector2(0.64, roof_start + 0.012), Vector2(0.67, roof_end - 0.02),
		Vector2(0.58, roof_end), Vector2(0.0, roof_end + 0.008),
	])
	draw_colored_polygon(roof, paint.darkened(0.06))
	_fill([Vector2(-0.52, roof_start + 0.008), Vector2(-0.18, roof_start - 0.002),
			Vector2(-0.18, roof_end - 0.008), Vector2(-0.52, roof_end - 0.014)],
			Color(1, 1, 1, 0.16))
	_draw_outline(roof, 0.5)
	# Cột A, C và cột B/D chia kính hông.
	var pillar := paint.darkened(0.2)
	var pillars := [0.5] if body_type in ["sedan", "pickup", "hatch"] else [0.36, 0.7]
	for side: float in [-1.0, 1.0]:
		_line([Vector2(side * 0.73, windshield + 0.012), Vector2(side * 0.62, roof_start + 0.008)],
				pillar, 1.6)
		_line([Vector2(side * 0.6, roof_end - 0.004), Vector2(side * 0.74, rear - 0.01)],
				pillar, 2.0)
		for at: float in pillars:
			var y := lerpf(roof_start, roof_end, at)
			_line([Vector2(side * 0.66, y), Vector2(side * 0.84, y)], pillar, 1.4)

	if shape.get("sunroof", false):
		var sunroof := [Vector2(-0.4, roof_start + 0.02), Vector2(0.4, roof_start + 0.02),
				Vector2(0.4, roof_start + 0.11), Vector2(-0.4, roof_start + 0.11)]
		_fill(sunroof, GLASS)
		_draw_outline(_points(sunroof), 0.5)
	if body_type in ["suv", "mpv"]:
		for side: float in [-1.0, 1.0]:
			_line([Vector2(side * 0.56, roof_start + 0.025), Vector2(side * 0.56, roof_end - 0.03)],
					OUTLINE, 1.9)
			_line([Vector2(side * 0.56, roof_start + 0.035), Vector2(side * 0.56, roof_end - 0.04)],
					CHROME, 0.7)
	# Cần ăng-ten vây cá.
	if body_type != "pickup":
		_fill([Vector2(0.0, roof_end - 0.06), Vector2(0.07, roof_end - 0.012),
				Vector2(-0.07, roof_end - 0.012)], paint.darkened(0.45))


## Thùng hàng của xe bán tải.
func _draw_bed(paint: Color, cabin_end: float) -> void:
	var bed := [Vector2(-0.82, cabin_end + 0.035), Vector2(0.82, cabin_end + 0.035),
			Vector2(0.82, 0.945), Vector2(-0.82, 0.945)]
	_fill(bed, Color(0.16, 0.16, 0.17))
	_draw_outline(_points(bed), 1.0)
	for x: float in [-0.55, -0.28, 0.0, 0.28, 0.55]:
		_line([Vector2(x, cabin_end + 0.06), Vector2(x, 0.92)], Color(0.32, 0.32, 0.34), 1.0)
	for side: float in [-1.0, 1.0]:
		_line([Vector2(side * 0.9, cabin_end + 0.02), Vector2(side * 0.9, 0.955)],
				paint.lightened(0.25), 0.9)


func _draw_mirrors(paint: Color, windshield: float) -> void:
	for side: float in [-1.0, 1.0]:
		var mirror := [Vector2(side * 0.86, windshield + 0.012),
				Vector2(side * 1.08, windshield + 0.014), Vector2(side * 1.15, windshield + 0.034),
				Vector2(side * 1.1, windshield + 0.05), Vector2(side * 0.88, windshield + 0.038)]
		_fill(mirror, paint if side < 0.0 else paint.darkened(0.2))
		_draw_outline(_points(mirror), 0.7)


func _draw_tail_lights() -> void:
	var red := Color(0.85, 0.08, 0.07).lerp(DULL, paint_wear * 0.5)
	for side: float in [-1.0, 1.0]:
		var lamp := [Vector2(side * 0.46, 0.963), Vector2(side * 0.74, 0.948),
				Vector2(side * 0.88, 0.918), Vector2(side * 0.85, 0.962), Vector2(side * 0.5, 0.982)]
		_fill(lamp, red)
		_draw_outline(_points(lamp), 0.55)


func _draw_wear() -> void:
	var count := roundi(body_wear * SCUFFS.size())
	for i in count:
		var at := _p(SCUFFS[i])
		draw_circle(at, _half * 0.17, Color(0.42, 0.22, 0.08, 0.45))
		draw_circle(at + Vector2(_half, _half) * 0.05, _half * 0.09, Color(0.3, 0.14, 0.04, 0.7))
		draw_line(at, at + Vector2(_half * 0.34, _half * 0.2), Color(0.15, 0.08, 0.02, 0.8),
				maxf(1.0, _half * 0.035), true)
	# Xe nát thì nứt kính lái.
	if body_wear > 0.6:
		var windshield: float = CABINS.get(body_type, CABINS["sedan"])[0]
		var crack := Color(1, 1, 1, 0.75)
		_line([Vector2(0.05, windshield + 0.01), Vector2(0.22, windshield + 0.045),
				Vector2(0.18, windshield + 0.075), Vector2(0.4, windshield + 0.1)], crack, 0.5)
		_line([Vector2(0.22, windshield + 0.045), Vector2(0.46, windshield + 0.04)], crack, 0.5)


## Bụi phủ toàn xe, bùn văng ở hai hông và đuôi.
func _draw_dirt(silhouette: PackedVector2Array) -> void:
	var mud := Color(0.4, 0.29, 0.16)
	draw_colored_polygon(silhouette, Color(mud, 0.2 * dirt))
	for i in 46:
		var side := -1.0 if i % 2 == 0 else 1.0
		var x := side * (0.88 - fmod(i * 0.173, 0.5))
		var y := 0.06 + fmod(i * 0.237, 0.9)
		draw_circle(_p(Vector2(x, y)), _half * (0.025 + (i % 5) * 0.016), Color(mud, 0.55 * dirt))
	for i in 16:
		var at := Vector2(-0.7 + fmod(i * 0.31, 1.4), 0.88 + fmod(i * 0.017, 0.09))
		draw_circle(_p(at), _half * 0.09, Color(mud, 0.4 * dirt))


## Vệt sáng chéo trên ca-pô, nóc, đuôi và một đốm lấp lánh.
func _draw_gloss(cabin: Array) -> void:
	for streak: Array in [[0.09, cabin[0] - 0.04], [cabin[1] + 0.03, cabin[2] - 0.05],
			[cabin[3] + 0.03, 0.93]]:
		var from: float = streak[0]
		var to: float = streak[1]
		if to <= from:
			continue
		_fill([Vector2(-0.5, from), Vector2(-0.24, from), Vector2(-0.4, to), Vector2(-0.58, to)],
				Color(1, 1, 1, 0.22))
	var glint := _p(Vector2(0.52, 0.13))
	var radius := _half * 0.3
	var star := PackedVector2Array()
	for i in 8:
		star.append(glint + Vector2.from_angle(i * PI / 4.0) * (radius if i % 2 == 0
				else radius * 0.2))
	draw_colored_polygon(star, Color(1, 1, 1, 0.95))
