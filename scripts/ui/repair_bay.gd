class_name RepairBay
extends Control
## Khoang sửa trong gara: xe nằm ngang (đầu quay trái), mỗi hạng mục một hoạt cảnh riêng.
## Sơn và đồng sơn thì xe "mới dần" từ đầu tới đuôi theo tiến độ.

const HEIGHT := 460.0
## Hạng mục giả cho cảnh rửa xe lúc mới nhập, và thời lượng của nó (giây).
const WASH := "wash"
const WASH_SECONDS := 6.0
const CAR_SIZE := Vector2(230, 483)
const OUTLINE := Color(0.12, 0.08, 0.06)
const STEEL := Color(0.8, 0.83, 0.87)

## Cảnh rửa xe chạy xong (chỉ phát một lần).
signal washed

var car: CarInstance
var part := ""
## true: vừa sửa xong, chỉ còn lấp lánh ăn mừng.
var done := false

var _paint := Color.WHITE
var _time := 0.0
var _progress := 0.0
var _sprite: CarSprite
var _clip: Control
var _fresh: CarSprite
var _overlay: Control
var _mechanic := Shopper.new()


static func create(shown: CarInstance, repair_part: String, finished: bool) -> RepairBay:
	var bay := RepairBay.new()
	bay.car = shown
	bay.part = repair_part
	bay.done = finished
	return bay


func _ready() -> void:
	custom_minimum_size = Vector2(0, HEIGHT)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_PASS
	_paint = Economy.model_of(car).colors[car.color_index]
	_sprite = _make_sprite()
	add_child(_sprite)
	if not done and part in ["paint", "body", WASH]:
		_clip = Control.new()
		_clip.clip_contents = true
		_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_clip)
		_fresh = _make_sprite()
		if part == "paint":
			_fresh.paint_wear = 0.0
		elif part == "body":
			_fresh.body_wear = 0.0
		else:
			# Nền còn bẩn, lớp trên đã sạch bóng, lộ dần.
			_sprite.dirt = 1.0
			_sprite.polished = false
		_clip.add_child(_fresh)
	_overlay = Control.new()
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.draw.connect(_draw_overlay)
	add_child(_overlay)
	_mechanic.look = {"style": "cap", "skin": PersonArt.SKINS[1], "hair": PersonArt.HAIRS[0],
			"shirt": Color("#2f5fa8"), "pants": Color("#27406e"), "height": 1.15}
	resized.connect(_layout)
	_layout()


func _make_sprite() -> CarSprite:
	var sprite := CarSprite.for_car(car, _paint, CAR_SIZE)
	sprite.size = CAR_SIZE
	sprite.pivot_offset = CAR_SIZE / 2.0
	sprite.rotation = -PI / 2.0
	return sprite


func _center() -> Vector2:
	return Vector2(size.x / 2.0, 235.0)


func _layout() -> void:
	_sprite.position = _center() - CAR_SIZE / 2.0
	_mechanic.pos = Vector2(size.x * 0.25, HEIGHT - 28.0)
	queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	if not done and part == WASH:
		var before := _progress
		_progress = minf(1.0, _progress + delta / WASH_SECONDS)
		if before < 1.0 and _progress >= 1.0:
			washed.emit.call_deferred()
	elif not done:
		var total := float(maxi(1, car.repair_end_unix - car.repair_start_unix))
		_progress = clampf((Time.get_unix_time_from_system() - car.repair_start_unix) / total,
				0.0, 1.0)
	if _clip:
		var left := _at(0.0, 0.0).x - 12.0
		_clip.position = Vector2(left, 0)
		_clip.size = Vector2((_at(0.0, 1.0).x - left + 12.0) * _reveal(), HEIGHT)
		_fresh.position = _sprite.position - _clip.position
	_move_mechanic(delta)
	_overlay.queue_redraw()


## Phần thân xe đã "mới" tính từ đầu xe; rửa xe thì xịt bọt trước rồi mới lộ.
func _reveal() -> float:
	return clampf((_progress - 0.3) / 0.7, 0.0, 1.0) if part == WASH else _progress


## Điểm trên xe (hx -1..1: -1 là bên sát thợ; y 0 đầu .. 1 đuôi) theo toạ độ khoang.
func _at(hx: float, y: float) -> Vector2:
	return _sprite.get_transform() * _sprite.point_at(Vector2(hx, y))


## Chỗ đang làm việc, để thợ đứng đúng bên.
func _work_point() -> Vector2:
	match part:
		"engine":
			return _at(-0.2, 0.15)
		"interior":
			return _at(-0.3, 0.52)
		"tires":
			return _wheel_hub()
		"body":
			return _weld_point()
		WASH:
			return _at(0.0, clampf(_reveal(), 0.05, 0.95))
		_:
			return _at(0.0, clampf(_progress, 0.05, 0.95))


func _move_mechanic(delta: float) -> void:
	_mechanic.clock += delta
	var target := _work_point().x - 62.0
	if done:
		_mechanic.pose = "point"
		_mechanic.view = "side"
		_mechanic.facing = 1.0
	elif absf(target - _mechanic.pos.x) > 6.0:
		var step := clampf(target - _mechanic.pos.x, -230.0 * delta, 230.0 * delta)
		_mechanic.pos.x += step
		_mechanic.phase += absf(step) / PersonArt.STEP_PIXELS * PI
		_mechanic.pose = "walk"
		_mechanic.view = "side"
		_mechanic.facing = signf(step)
	else:
		_mechanic.pose = "work"
		_mechanic.view = "side"
		_mechanic.facing = 1.0


# --- Nền khoang ---

func _draw() -> void:
	var w := size.x
	draw_rect(Rect2(0, 0, w, HEIGHT), Color("#9ca1a6"))
	draw_rect(Rect2(0, 0, w, 96), Color("#5d6b78"))
	var x := 12.0
	while x < w:
		draw_line(Vector2(x, 0), Vector2(x, 96), Color("#4f5c68"), 8.0)
		x += 30.0
	draw_rect(Rect2(0, 96, w, 10), Color(0, 0, 0, 0.2))
	# Bảng treo đồ nghề.
	draw_rect(Rect2(w - 250, 12, 230, 72), Color("#c79a5b"))
	for i in 4:
		var at := Vector2(w - 222 + i * 56, 24)
		draw_line(at, at + Vector2(0, 44), STEEL, 8.0)
		draw_circle(at + Vector2(0, 46 if i % 2 == 0 else 0), 11, STEEL)
		draw_circle(at + Vector2(0, 46 if i % 2 == 0 else 0), 5, Color("#c79a5b"))
	for y: float in [150.0, 270.0, 390.0]:
		draw_line(Vector2(0, y), Vector2(w, y), Color("#8c9196"), 2.0)
	# Trụ cầu nâng và bệ đỡ.
	var center := _center()
	for dx: float in [-150.0, 150.0]:
		draw_rect(Rect2(center.x + dx - 22, center.y - 150, 44, 300), Color("#e0a92e"))
		draw_rect(Rect2(center.x + dx - 22, center.y - 150, 44, 300), OUTLINE, false, 3.0)
	draw_rect(Rect2(center.x - 270, center.y + 125, 540, 10), Color("#f2c230"))


# --- Hiệu ứng ---

func _draw_overlay() -> void:
	if done:
		_draw_done()
	else:
		match part:
			"engine":
				_draw_engine()
			"body":
				_draw_body()
			"interior":
				_draw_interior()
			"tires":
				_draw_tires()
			"paint":
				_draw_paint()
			WASH:
				_draw_wash()
	PersonArt.draw(_overlay, _mechanic)
	var title := _title()
	var font := ThemeDB.fallback_font
	_overlay.draw_string_outline(font, Vector2(20, 58), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 38,
			10, OUTLINE)
	_overlay.draw_string(font, Vector2(20, 58), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 38,
			Color("#8dff8d") if done else Color.WHITE)


func _title() -> String:
	if part == WASH:
		return tr("GARAGE_BAY_WASH_DONE") if done \
				else tr("GARAGE_BAY_WASH") % roundi(_progress * 100)
	var part_name := tr("PART_" + part.to_upper())
	return tr("GARAGE_BAY_DONE") % part_name if done \
			else tr("GARAGE_BAY_WORK") % [part_name, roundi(_progress * 100)]


func _quad(points: Array, fill: Color) -> void:
	var polygon := PackedVector2Array(points)
	_overlay.draw_colored_polygon(polygon, fill)
	polygon.append(polygon[0])
	_overlay.draw_polyline(polygon, OUTLINE, 2.5, true)


## Mở nắp ca-pô, lộ khoang máy; cờ lê vặn ốc, khói bốc lên.
func _draw_engine() -> void:
	# Nắp ca-pô dựng lên phía đầu xe.
	var paint := _paint
	_quad([_at(0.72, 0.045), _at(-0.72, 0.045), _at(-0.62, -0.07), _at(0.62, -0.07)],
			paint.darkened(0.15))
	_quad([_at(0.72, 0.05), _at(-0.72, 0.05), _at(-0.7, 0.27), _at(0.7, 0.27)],
			Color("#23252a"))
	_quad([_at(0.42, 0.09), _at(-0.42, 0.09), _at(-0.42, 0.22), _at(0.42, 0.22)],
			Color("#8e959d"))
	for i in 4:
		var cap := _at(0.27 - i * 0.18, 0.13)
		_overlay.draw_circle(cap, 8, Color("#3c4148"))
		_overlay.draw_circle(cap, 3, STEEL)
	_overlay.draw_polyline(PackedVector2Array([_at(0.5, 0.07), _at(0.55, 0.16), _at(0.35, 0.24)]),
			Color("#c0392b"), 6.0, true)
	_overlay.draw_polyline(PackedVector2Array([_at(-0.45, 0.2), _at(-0.58, 0.14), _at(-0.45, 0.07)]),
			Color("#111214"), 9.0, true)
	var pulley := _at(-0.12, 0.215)
	_overlay.draw_circle(pulley, 13, Color("#33373d"))
	for i in 3:
		var arm := Vector2.from_angle(_time * 7.0 + i * TAU / 3.0) * 11.0
		_overlay.draw_line(pulley, pulley + arm, STEEL, 3.0)
	_wrench(_at(-0.27, 0.13), 2.0 + sin(_time * 6.0) * 0.55)
	for i in 7:
		var life := fmod(_time * 0.6 + i / 7.0, 1.0)
		var at := _at(0.3, 0.12) + Vector2(sin(life * 7.0 + i) * 16.0, -life * 110.0)
		_overlay.draw_circle(at, 9.0 + life * 20.0, Color(0.85, 0.86, 0.9, 0.45 * (1.0 - life)))


func _weld_point() -> Vector2:
	# Hàn ngay trước đường "đã làm xong".
	var y := clampf(_progress + 0.04, 0.06, 0.94)
	var side: float = [-0.72, -0.3, -0.62, -0.1][int(_time / 1.1) % 4]
	return _at(side, y)


## Hàn và gõ nắn vỏ: tia lửa bắn, búa gõ.
func _draw_body() -> void:
	var spot := _weld_point()
	var flicker := 0.7 + 0.3 * sin(_time * 47.0)
	_overlay.draw_circle(spot, 42.0 * flicker, Color(0.6, 0.8, 1.0, 0.25))
	_overlay.draw_circle(spot, 14.0 * flicker, Color(1.0, 1.0, 0.85))
	for i in 22:
		var life := fmod(_time * 2.2 + i * 0.137, 1.0)
		var way := Vector2.from_angle(i * 2.39) * (60.0 + (i % 5) * 18.0)
		var at := spot + way * life + Vector2(0, 90.0 * life * life)
		_overlay.draw_line(at, at - way.normalized() * 11.0 * (1.0 - life),
				Color(1.0, 0.75 + 0.25 * (1.0 - life), 0.2, 1.0 - life), 3.0, true)
	# Mỏ hàn.
	_overlay.draw_line(spot, spot + Vector2(-34, 46), OUTLINE, 11.0, true)
	_overlay.draw_line(spot, spot + Vector2(-34, 46), Color("#d98c1f"), 7.0, true)
	var dent := _at(0.45, clampf(_progress + 0.14, 0.1, 0.9))
	var swing := absf(sin(_time * 5.5))
	var head := dent + Vector2(0, -46.0 * swing)
	_overlay.draw_line(head, head + Vector2(40, -30), Color("#8a5a2b"), 8.0, true)
	_quad([head + Vector2(-9, -13), head + Vector2(9, -13), head + Vector2(9, 5),
			head + Vector2(-9, 5)], Color("#6b7178"))
	if swing < 0.25:
		for i in 6:
			var way := Vector2.from_angle(i * TAU / 6.0)
			_overlay.draw_line(dent + way * 12.0, dent + way * 28.0, Color("#fff3b0"), 4.0, true)


## Mở cửa, nhìn vào ghế; máy hút bụi chạy qua lại.
func _draw_interior() -> void:
	var cabin: Array = CarSprite.CABINS.get(_sprite.body_type, CarSprite.CABINS["sedan"])
	var front: float = cabin[1] - 0.03
	var rear: float = cabin[2] + 0.02
	for side: float in [-1.0, 1.0]:
		var hinge := _at(side * 0.95, front)
		var swing := Vector2(100, -side * 62)
		_quad([hinge, hinge + swing, hinge + swing + Vector2(8, -side * 12),
				hinge + Vector2(6, -side * 12)], _paint.darkened(0.12))
	_quad([_at(0.68, front), _at(-0.68, front), _at(-0.68, rear), _at(0.68, rear)],
			Color("#3a2f2a"))
	var seat := Color("#a9744a").lerp(Color("#d29a66"), _progress)
	for hx: float in [0.36, -0.36]:
		var y := front + 0.035
		_quad([_at(hx + 0.24, y), _at(hx - 0.24, y), _at(hx - 0.24, y + 0.1),
				_at(hx + 0.24, y + 0.1)], seat)
		_quad([_at(hx + 0.24, y + 0.085), _at(hx - 0.24, y + 0.085), _at(hx - 0.2, y + 0.125),
				_at(hx + 0.2, y + 0.125)], seat.darkened(0.2))
	_quad([_at(0.58, rear - 0.1), _at(-0.58, rear - 0.1), _at(-0.58, rear - 0.015),
			_at(0.58, rear - 0.015)], seat)
	# Vết bẩn vơi dần.
	for i in roundi((1.0 - _progress) * 14.0):
		var at := _at(sin(i * 2.7) * 0.55, front + fmod(i * 0.137, 1.0) * (rear - front - 0.04))
		_overlay.draw_circle(at, 7 + i % 3 * 2, Color(0.2, 0.13, 0.07, 0.75))
	var nozzle := _at(sin(_time * 2.3) * 0.5, lerpf(front, rear, 0.5 + 0.4 * sin(_time * 1.4)))
	var tank := Vector2(_center().x + 200, HEIGHT - 55)
	var hose := PackedVector2Array()
	for i in 17:
		var t := i / 16.0
		hose.append(tank.lerp(nozzle, t) + Vector2(0, sin(t * PI) * 60.0))
	_overlay.draw_polyline(hose, Color("#2b2d31"), 11.0, true)
	_overlay.draw_circle(tank, 34, Color("#c83a34"))
	_overlay.draw_arc(tank, 34, 0, TAU, 28, OUTLINE, 3.0, true)
	_overlay.draw_circle(tank, 12, STEEL)
	_quad([nozzle + Vector2(-22, -8), nozzle + Vector2(22, -8), nozzle + Vector2(16, 12),
			nozzle + Vector2(-16, 12)], Color("#4a4f57"))
	for i in 8:
		var life := fmod(_time * 1.6 + i / 8.0, 1.0)
		var at := nozzle + Vector2.from_angle(i * TAU / 8.0) * 48.0 * (1.0 - life)
		_overlay.draw_circle(at, 4.0 * (1.0 - life) + 1.0, Color(1, 1, 1, 0.8))


func _wheel_hub() -> Vector2:
	var index := int(_time / 1.6) % 4
	return _at(-1.0 if index < 2 else 1.0, 0.19 if index % 2 == 0 else 0.78)


## Tháo từng bánh, súng bắn ốc quay, lốp mới chờ sẵn.
func _draw_tires() -> void:
	var hub := _wheel_hub()
	var out := signf(hub.y - _center().y)
	var phase := fmod(_time, 1.6) / 1.6
	# Bánh trượt ra rồi lắp lại.
	var slide := sin(phase * PI) * 62.0
	var wheel := hub + Vector2(0, out * slide)
	_overlay.draw_circle(hub, 20, Color("#1b1c1f"))
	_overlay.draw_circle(hub, 9, Color("#a5572f"))
	_tire(wheel, 40.0, _time * 4.0)
	# Súng bắn ốc rung khi đang tháo/lắp.
	if phase < 0.2 or phase > 0.8:
		var shake := Vector2(sin(_time * 90.0) * 3.0, 0)
		var tip := wheel + shake
		_overlay.draw_line(tip, tip + Vector2(-48, out * 18), OUTLINE, 17.0, true)
		_overlay.draw_line(tip, tip + Vector2(-48, out * 18), Color("#e0a92e"), 12.0, true)
		_overlay.draw_circle(tip, 8, STEEL)
		for i in 5:
			var way := Vector2.from_angle(_time * 20.0 + i * TAU / 5.0)
			_overlay.draw_line(tip + way * 46.0, tip + way * 60.0, Color("#fff3b0"), 4.0, true)
	var fresh := roundi((1.0 - _progress) * 4.0)
	for i in fresh:
		_tire(Vector2(size.x - 60, HEIGHT - 52 - i * 30), 40.0, 0.0)


func _tire(at: Vector2, radius: float, spin: float) -> void:
	_overlay.draw_circle(at + Vector2(5, 7), radius, Color(0, 0, 0, 0.25))
	_overlay.draw_circle(at, radius, Color("#1f2023"))
	_overlay.draw_arc(at, radius * 0.8, 0, TAU, 28, Color("#42434a"), 5.0, true)
	_overlay.draw_circle(at, radius * 0.55, STEEL)
	for i in 5:
		var way := Vector2.from_angle(spin + i * TAU / 5.0)
		_overlay.draw_line(at, at + way * radius * 0.52, Color("#6d737b"), 5.0, true)
	_overlay.draw_circle(at, radius * 0.16, Color("#4a4e55"))


## Súng phun đi theo mép sơn mới, quét ngang thân xe.
func _draw_paint() -> void:
	var y := clampf(_progress, 0.03, 0.97)
	var sweep := sin(_time * 3.6)
	var target := _at(sweep * 0.85, y)
	var gun := target + Vector2(78, -8)
	for i in 26:
		var life := fmod(_time * 2.8 + i / 26.0, 1.0)
		var spread := sin(i * 4.1) * 42.0 * life
		var at := gun.lerp(target, life) + Vector2(0, spread)
		_overlay.draw_circle(at, 3.0 + life * 10.0, Color(_paint, 0.55 * (1.0 - life * 0.7)))
	_overlay.draw_polyline(PackedVector2Array([gun + Vector2(18, 4), gun + Vector2(70, 60),
			Vector2(size.x, HEIGHT - 30)]), Color("#2b2d31"), 7.0, true)
	_quad([gun + Vector2(-4, -9), gun + Vector2(30, -9), gun + Vector2(30, 9),
			gun + Vector2(-4, 9)], STEEL)
	_quad([gun + Vector2(14, 9), gun + Vector2(28, 9), gun + Vector2(36, 34),
			gun + Vector2(22, 34)], Color("#4a4f57"))
	_overlay.draw_circle(gun + Vector2(14, -22), 15, _paint)
	_overlay.draw_arc(gun + Vector2(14, -22), 15, 0, TAU, 20, OUTLINE, 2.5, true)


## Xịt bọt, xả nước, rồi đánh bóng từ đầu tới đuôi.
func _draw_wash() -> void:
	var edge := _reveal()
	# Bọt phủ phần chưa xả, dày dần trong lúc xịt.
	var foam := roundi(clampf(_progress / 0.3, 0.0, 1.0) * 90.0)
	for i in foam:
		var y := 0.04 + fmod(i * 0.618, 0.92)
		if y < edge:
			continue
		var at := _at(sin(i * 12.9) * 0.92, y)
		var radius := 9.0 + (i % 4) * 4.0 + sin(_time * 5.0 + i) * 1.5
		_overlay.draw_circle(at, radius, Color(1, 1, 1, 0.9))
		_overlay.draw_arc(at, radius, 0, TAU, 16, Color(0.6, 0.78, 0.92, 0.8), 1.5, true)
	if _progress < 0.65:
		# Vòi xịt quét ngang xe.
		var spray_y := fmod(_progress * 3.0, 1.0) if _progress < 0.3 else edge
		var target := _at(sin(_time * 4.0) * 0.85, clampf(spray_y, 0.05, 0.95))
		var nozzle := target + Vector2(90, -70)
		for i in 28:
			var life := fmod(_time * 2.6 + i / 28.0, 1.0)
			var at := nozzle.lerp(target, life) + Vector2(sin(i * 3.7), cos(i * 5.3)) * 34.0 * life
			_overlay.draw_circle(at, 3.0 + life * 4.0, Color(0.55, 0.8, 1.0, 0.8 * (1.0 - life * 0.6)))
		_overlay.draw_polyline(PackedVector2Array([nozzle, nozzle + Vector2(60, -18),
				Vector2(size.x, 120)]), Color("#2f77a8"), 9.0, true)
		_overlay.draw_line(nozzle + Vector2(10, -2), nozzle + Vector2(-16, 12), STEEL, 11.0, true)
	else:
		# Máy đánh bóng xoay tròn ngay mép đã sạch.
		var pad := _at(sin(_time * 3.2) * 0.7, clampf(edge, 0.06, 0.94))
		_overlay.draw_circle(pad, 33, OUTLINE)
		_overlay.draw_circle(pad, 30, Color("#f2c230"))
		for i in 4:
			_overlay.draw_arc(pad, 21, _time * 14.0 + i * PI / 2.0, _time * 14.0 + i * PI / 2.0 + 0.9,
					8, Color.WHITE, 5.0, true)
		_overlay.draw_line(pad, pad + Vector2(48, 36), OUTLINE, 18.0, true)
		_overlay.draw_line(pad, pad + Vector2(48, 36), Color("#c83a34"), 13.0, true)
	# Xô nước xà phòng.
	var bucket := Vector2(size.x - 64, HEIGHT - 52)
	_overlay.draw_circle(bucket, 32, Color("#2e8bd0"))
	_overlay.draw_arc(bucket, 32, 0, TAU, 28, OUTLINE, 3.0, true)
	for i in 6:
		_overlay.draw_circle(bucket + Vector2(sin(i * 2.4), cos(i * 3.1)) * 17.0, 10, Color.WHITE)


## Sửa xong: sao lấp lánh quanh xe.
func _draw_done() -> void:
	for i in 14:
		var life := fmod(_time * 0.9 + i * 0.173, 1.0)
		var at := _at(sin(i * 2.3) * 1.1, fmod(i * 0.263, 1.0))
		var radius := sin(life * PI) * (20.0 + i % 3 * 8.0)
		var star := PackedVector2Array()
		for p in 8:
			star.append(at + Vector2.from_angle(p * PI / 4.0) * (radius if p % 2 == 0
					else radius * 0.25))
		if radius > 2.0:
			_overlay.draw_colored_polygon(star, Color(1.0, 0.97, 0.55, 0.95))


## Cờ lê xoay quanh con ốc.
func _wrench(bolt: Vector2, angle: float) -> void:
	var tail := bolt + Vector2.from_angle(angle) * 72.0
	_overlay.draw_line(bolt, tail, OUTLINE, 15.0, true)
	_overlay.draw_line(bolt, tail, STEEL, 10.0, true)
	_overlay.draw_circle(bolt, 15, OUTLINE)
	_overlay.draw_circle(bolt, 12, STEEL)
	_overlay.draw_circle(bolt, 6, Color("#3c4148"))
