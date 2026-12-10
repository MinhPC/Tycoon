class_name PersonArt
## Vẽ người (nghiêng, trước, sau), tỉ lệ người thật (cao ~100 đơn vị, đầu ~1/6).
## Toạ độ cục bộ: gốc ở bàn chân, mặt quay về +x; hướng trái thì lật ngang.

const HEIGHT_SCALE := 1.35
## Quãng đường mỗi bước chân (px), để chân không bị trượt.
const STEP_PIXELS := 54.0
const OUTLINE := Color(0.13, 0.08, 0.06)

const SKINS: Array[Color] = [Color("#f4c7a1"), Color("#e8b088"), Color("#c98d63")]
const HAIRS: Array[Color] = [Color("#17120f"), Color("#33211a"), Color("#5a3a28"),
		Color("#8d8a88")]
const SHIRTS: Array[Color] = [Color("#c94f4a"), Color("#3d6fa8"), Color("#e9e6df"),
		Color("#55785a"), Color("#6b5b8c"), Color("#d99a3d")]
const PANTS: Array[Color] = [Color("#2f3b52"), Color("#3a3a3f"), Color("#8a7558"),
		Color("#4d6b8f")]
## "short" tóc ngắn, "long" tóc dài mặc váy, "cap" mũ lưỡi trai, "nonla" nón lá.
const STYLES: Array[String] = ["short", "long", "cap", "nonla"]


## Ngoại hình của một người; `index` giúp các khách không trùng kiểu.
static func random_look(index: int) -> Dictionary:
	return {
		"style": STYLES[index % STYLES.size()],
		"skin": SKINS.pick_random(),
		"hair": HAIRS.pick_random(),
		"shirt": SHIRTS.pick_random(),
		"pants": PANTS.pick_random(),
		"height": randf_range(0.94, 1.06),
	}


static func draw(canvas: CanvasItem, who: Shopper) -> void:
	var look: Dictionary = who.look
	var scale: float = HEIGHT_SCALE * look["height"]
	# Bóng dưới chân (người ngồi sau bàn thì không có).
	if who.pose != "sit":
		canvas.draw_set_transform(who.pos, 0.0, Vector2(scale, scale * 0.28))
		canvas.draw_circle(Vector2.ZERO, 17.0, Color(0, 0, 0, 0.22))
	var flip := who.facing if who.view == "side" else 1.0
	canvas.draw_set_transform(who.pos, 0.0, Vector2(scale * flip, scale))
	if who.view == "side":
		_draw_side(canvas, who)
	else:
		_draw_straight(canvas, who)
	canvas.draw_set_transform(who.pos, 0.0, Vector2(scale, scale))
	if not who.bubble.is_empty():
		_bubble(canvas, who.bubble, who.clock)
	canvas.draw_set_transform(Vector2.ZERO)


static func _draw_side(canvas: CanvasItem, who: Shopper) -> void:
	var look: Dictionary = who.look
	var style: String = look["style"]
	var skin: Color = look["skin"]
	var shirt: Color = look["shirt"]
	var pants: Color = look["pants"]
	var walking := who.pose == "walk"
	# Đang đi thì nhấp nhô, đứng thì thở nhẹ.
	var lift := Vector2(0, -absf(cos(who.phase)) * 2.2 if walking else sin(who.clock * 2.2) * 0.5)
	var hip := Vector2(0, -49) + lift
	var shoulder := Vector2(1, -76) + lift
	# Góc [bắp tay, cẳng tay] của tay xa và tay gần.
	var swing := sin(who.phase) * 0.45 if walking else 0.0
	var far_arm := Vector2(swing, swing + 0.35) if walking else Vector2(-0.04, 0.12)
	var near_arm := Vector2(-swing, -swing + 0.35) if walking else Vector2(0.04, 0.16)
	match who.pose:
		"think":
			# Tay chống cằm, tay kia đỡ khuỷu.
			near_arm = Vector2(0.45, 2.75)
			far_arm = Vector2(0.15, 1.5)
		"point":
			near_arm = Vector2(1.35 + sin(who.clock * 5.0) * 0.08, 1.7)
		"phone":
			near_arm = Vector2(0.15, 2.2)
		"work":
			# Hai tay đưa ra trước, nhịp lên xuống như đang vặn/gõ.
			var beat := sin(who.clock * 9.0)
			near_arm = Vector2(1.0 + beat * 0.35, 1.9 + beat * 0.4)
			far_arm = Vector2(0.8 - beat * 0.2, 1.6)

	_arm(canvas, shoulder, far_arm, shirt.darkened(0.3), skin.darkened(0.2))
	var legs := [who.phase + PI, who.phase]
	for i in 2:
		var tint := 0.3 if i == 0 else 0.0
		var thigh := sin(legs[i]) * 0.42 if walking else (-0.09 if i == 0 else 0.07)
		# Gối gập khi chân đang đưa ra trước.
		var shin := thigh - maxf(0.0, cos(legs[i])) * 0.75 if walking else thigh * 0.4
		_leg(canvas, hip, Vector2(thigh, shin), pants.darkened(tint), skin.darkened(tint * 0.6),
				style == "long")

	if style == "long":
		_shape(canvas, [Vector2(-8, -54), Vector2(8, -54), Vector2(13, -31), Vector2(-12, -31)],
				lift, pants)
	_shape(canvas, [Vector2(-8, -48), Vector2(8, -48), Vector2(8, -62), Vector2(11, -72),
			Vector2(7, -80), Vector2(0, -82), Vector2(-7, -79), Vector2(-9, -70),
			Vector2(-7, -60)], lift, shirt)
	# Mảng tối phía lưng cho thân có khối.
	canvas.draw_colored_polygon(_moved([Vector2(-8, -48), Vector2(-3, -48), Vector2(-3, -62),
			Vector2(-5, -78), Vector2(-9, -70), Vector2(-7, -60)], lift), Color(0, 0, 0, 0.16))

	var nod := Vector2(1.5, 1.0) if who.pose == "phone" else Vector2.ZERO
	_head(canvas, Vector2(2, -91) + lift + nod, look)
	var hand := _arm(canvas, shoulder, near_arm, shirt.lightened(0.06), skin)
	if who.pose == "phone":
		_shape(canvas, [Vector2(-1, -7), Vector2(3, -7), Vector2(3, 2), Vector2(-1, 2)], hand,
				Color(0.15, 0.17, 0.2))


## Nhìn từ trước hoặc sau, dùng khi đi dọc màn hình.
static func _draw_straight(canvas: CanvasItem, who: Shopper) -> void:
	var look: Dictionary = who.look
	var style: String = look["style"]
	var skin: Color = look["skin"]
	var shirt: Color = look["shirt"]
	var pants: Color = look["pants"]
	var back := who.view == "back"
	# Ngồi thì chỉ vẽ nửa trên, thở nhẹ.
	var sitting := who.pose == "sit"
	var step := 0.0 if sitting else sin(who.phase)
	var lift := Vector2(0, sin(who.clock * 2.2) * 0.5 if sitting else -absf(cos(who.phase)) * 2.0)
	for side: float in [-1.0, 1.0]:
		if not sitting:
			# Chân đang bước thì nhấc lên.
			var raise := maxf(0.0, step * side) * 6.0
			var foot := Vector2(side * 5.0, -3.0 - raise)
			_limb(canvas, [Vector2(side * 5.0, -48) + lift,
					Vector2(side * 5.0, -26 - raise * 0.5), foot],
					6.0 if style == "long" else 7.5, skin if style == "long" else pants)
			_limb(canvas, [foot, foot + Vector2(side * 1.5, 2)], 6.0, Color(0.2, 0.16, 0.15))
		var swing := step * side * 3.0
		var elbow := Vector2(side * 14.0, -62 - swing) + lift
		var hand := Vector2(side * 14.5, -49 - swing * 1.8) + lift
		_limb(canvas, [elbow, hand], 4.2, skin)
		_limb(canvas, [Vector2(side * 10.0, -76) + lift, elbow], 6.2, shirt.darkened(0.1))
		canvas.draw_circle(hand, 2.8, skin)
	if style == "long" and not sitting:
		_shape(canvas, [Vector2(-10, -54), Vector2(10, -54), Vector2(15, -31), Vector2(-15, -31)],
				lift, pants)
	_shape(canvas, [Vector2(-9, -48), Vector2(9, -48), Vector2(9, -62), Vector2(12, -76),
			Vector2(6, -81), Vector2(-6, -81), Vector2(-12, -76), Vector2(-9, -62)], lift, shirt)

	var at := Vector2(0, -91) + lift
	var hair: Color = look["hair"]
	_limb(canvas, [at + Vector2(0, 5), at + Vector2(0, 10)], 5.0, skin.darkened(0.12))
	canvas.draw_circle(at, 9.6, OUTLINE)
	canvas.draw_circle(at, 8.5, hair if back else skin)
	if back:
		if style == "long":
			_shape(canvas, [Vector2(-9, -4), Vector2(9, -4), Vector2(11, 14), Vector2(-11, 14)],
					at, hair)
	else:
		_shape(canvas, [Vector2(-9.5, -1), Vector2(-7, -8), Vector2(0, -10.5), Vector2(7, -8),
				Vector2(9.5, -1), Vector2(5, -4.5), Vector2(-5, -4.5)], at, hair)
		for x: float in [-3.4, 3.4]:
			canvas.draw_circle(at + Vector2(x, -0.5), 1.2, OUTLINE)
		canvas.draw_line(at + Vector2(-2, 4.5), at + Vector2(2, 4.5), skin.darkened(0.45), 1.0, true)
		if style == "long":
			for side: float in [-1.0, 1.0]:
				_limb(canvas, [at + Vector2(side * 9, -2), at + Vector2(side * 10, 10)], 3.5, hair)
	match style:
		"cap":
			var cap: Color = pants.lightened(0.15)
			_shape(canvas, [Vector2(-9.5, -4), Vector2(-7, -10.5), Vector2(0, -12.5),
					Vector2(7, -10.5), Vector2(9.5, -4)], at, cap)
			if not back:
				_limb(canvas, [at + Vector2(-6, -3.5), at + Vector2(6, -3.5)], 2.0, cap.darkened(0.2))
		"nonla":
			_shape(canvas, [Vector2(-18, -4), Vector2(0, -18), Vector2(18, -4)], at,
					Color("#e8d39a"))


## Bong bóng suy nghĩ trên đầu.
static func _bubble(canvas: CanvasItem, kind: String, clock: float) -> void:
	var at := Vector2(0, -122 + sin(clock * 3.0) * 1.5)
	canvas.draw_circle(at + Vector2(-5, 13), 2.5, Color.WHITE)
	canvas.draw_circle(at, 12.5, OUTLINE)
	canvas.draw_circle(at, 11.2, Color.WHITE)
	match kind:
		"heart":
			var red := Color("#e0383e")
			canvas.draw_circle(at + Vector2(-3, -2), 3.8, red)
			canvas.draw_circle(at + Vector2(3, -2), 3.8, red)
			canvas.draw_colored_polygon(PackedVector2Array([at + Vector2(-6.6, -0.8),
					at + Vector2(6.6, -0.8), at + Vector2(0, 7)]), red)
		"dots":
			for i in 3:
				canvas.draw_circle(at + Vector2((i - 1) * 6, 0), 2.0, OUTLINE)
		_:
			canvas.draw_string(ThemeDB.fallback_font, at + Vector2(-5, 6.5), kind,
					HORIZONTAL_ALIGNMENT_LEFT, -1, 18, OUTLINE)


static func _moved(points: Array, offset: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for point: Vector2 in points:
		out.append(point + offset)
	return out


static func _shape(canvas: CanvasItem, points: Array, offset: Vector2, fill: Color) -> void:
	var polygon := _moved(points, offset)
	canvas.draw_colored_polygon(polygon, fill)
	polygon.append(polygon[0])
	canvas.draw_polyline(polygon, OUTLINE, 1.3, true)


## Một đốt tay/chân: viền trước, màu sau, hai đầu bo tròn.
static func _limb(canvas: CanvasItem, points: Array, width: float, fill: Color) -> void:
	for layer: Array in [[width + 2.2, OUTLINE], [width, fill]]:
		for i in points.size() - 1:
			canvas.draw_line(points[i], points[i + 1], layer[1], layer[0], true)
		for point: Vector2 in points:
			canvas.draw_circle(point, layer[0] / 2.0, layer[1])


## `angles` = góc [đùi, ống chân] so với phương thẳng đứng.
static func _leg(canvas: CanvasItem, hip: Vector2, angles: Vector2, pants: Color, skin: Color,
		bare: bool) -> void:
	var knee := hip + Vector2(sin(angles.x), cos(angles.x)) * 24.0
	var ankle := knee + Vector2(sin(angles.y), cos(angles.y)) * 22.0
	_limb(canvas, [hip, knee, ankle], 6.0 if bare else 7.5, skin if bare else pants)
	_limb(canvas, [ankle + Vector2(0, 1.5), ankle + Vector2(7, 2.5)], 4.5, Color(0.2, 0.16, 0.15))


## `angles` = góc [bắp tay, cẳng tay]; trả về vị trí bàn tay.
static func _arm(canvas: CanvasItem, shoulder: Vector2, angles: Vector2, sleeve: Color,
		skin: Color) -> Vector2:
	var elbow := shoulder + Vector2(sin(angles.x), cos(angles.x)) * 15.0
	var hand := elbow + Vector2(sin(angles.y), cos(angles.y)) * 13.0
	_limb(canvas, [elbow, hand], 4.2, skin)
	_limb(canvas, [shoulder, elbow], 6.2, sleeve)
	canvas.draw_circle(hand, 2.8, skin)
	return hand


static func _head(canvas: CanvasItem, at: Vector2, look: Dictionary) -> void:
	var style: String = look["style"]
	var skin: Color = look["skin"]
	var hair: Color = look["hair"]
	if style == "long":
		_shape(canvas, [Vector2(-3, -10), Vector2(-10, -4), Vector2(-12, 12), Vector2(-4, 15),
				Vector2(0, 2)], at, hair)
	_limb(canvas, [at + Vector2(-1, 5), at + Vector2(-1, 10)], 5.0, skin.darkened(0.12))
	canvas.draw_circle(at, 9.6, OUTLINE)
	canvas.draw_circle(at, 8.5, skin)
	# Mũi, mắt, miệng, tai.
	canvas.draw_colored_polygon(_moved([Vector2(7.8, -2), Vector2(11, 1.5), Vector2(7.8, 2.5)],
			at), skin)
	canvas.draw_circle(at + Vector2(4.6, -1.2), 1.2, OUTLINE)
	canvas.draw_line(at + Vector2(4, 4.6), at + Vector2(7, 4.2), skin.darkened(0.45), 1.0, true)
	canvas.draw_circle(at + Vector2(-1.5, 0.8), 2.0, skin.darkened(0.18))
	_shape(canvas, [Vector2(7, -5), Vector2(4, -9.5), Vector2(-3, -10.5), Vector2(-8.5, -6),
			Vector2(-9.5, 1), Vector2(-6, 5), Vector2(-4, -1), Vector2(0, -4.5)], at, hair)
	match style:
		"cap":
			var cap: Color = look["pants"].lightened(0.15)
			_shape(canvas, [Vector2(-9.5, -4), Vector2(-7, -10), Vector2(0, -12.5),
					Vector2(7, -9.5), Vector2(8.5, -5), Vector2(15, -4), Vector2(14, -2.5),
					Vector2(6, -4)], at, cap)
		"nonla":
			_shape(canvas, [Vector2(-17, -4), Vector2(0, -18), Vector2(18, -4)], at,
					Color("#e8d39a"))
			canvas.draw_line(at + Vector2(0, -18), at + Vector2(7, -5), Color("#bfa466"), 0.8, true)
			canvas.draw_line(at + Vector2(0, -18), at + Vector2(-7, -5), Color("#bfa466"), 0.8, true)
