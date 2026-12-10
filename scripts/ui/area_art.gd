class_name AreaArt
extends Control
## Bối cảnh một khu trong salon, vẽ bằng code theo góc nhìn từ trên xuống.
## Đồ trang trí chỉ nằm ở viền, chừa phần giữa cho xe, slot và khách.

## Màu nền sân trưng bày theo khu đã mở.
var tint := Color("#e9dcb4"):
	set(value):
		tint = value
		queue_redraw()
## Từ khu "salon trong nhà" trở đi thì lát gạch bóng, tường kính.
var indoor := false:
	set(value):
		indoor = value
		queue_redraw()

var _key := ""
## Hạt giống cố định để vân nền không nhảy mỗi lần vẽ lại.
var _rng := RandomNumberGenerator.new()


static func create(area_key: String) -> AreaArt:
	var art := AreaArt.new()
	art._key = area_key
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return art


func _draw() -> void:
	_rng.seed = hash(_key)
	match _key:
		"GROUND":
			_ground()
		"AREA_OFFICE":
			_office()
		"AREA_GARAGE":
			_garage()
		"AREA_SHOWROOM":
			_showroom()
		"AREA_PARKING":
			_parking()
		"AREA_ROAD":
			_road()


# --- Các khu ---

func _ground() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#6fae4a"))
	for i in 260:
		var at := _random_point(Rect2(Vector2.ZERO, size))
		draw_circle(at, _rng.randf_range(8.0, 34.0),
				Color("#7fbd55" if i % 2 == 0 else "#639f41", 0.35))
	for i in 420:
		var at := _random_point(Rect2(Vector2.ZERO, size))
		draw_line(at, at + Vector2(_rng.randf_range(-4, 4), -9), Color("#4f8a33", 0.7), 2.0)
	# Khoảng vườn giữa văn phòng và sân: lối đá, biển hiệu, cây.
	for i in 4:
		_box(Rect2(size.x * 0.2 - 34, size.y * (0.276 + i * 0.028), 68, 40), Color("#c9c2b4"), 12)
	_signboard(Rect2(size.x * 0.045, size.y * 0.33, size.x * 0.11, 62))
	for tree: Vector3 in [Vector3(0.34, 0.31, 46), Vector3(0.38, 0.355, 32),
			Vector3(0.07, 0.295, 34), Vector3(0.0, 0.71, 40), Vector3(1.0, 0.39, 34),
			Vector3(1.0, 0.7, 42)]:
		_tree(Vector2(tree.x * size.x, tree.y * size.y), tree.z)


func _office() -> void:
	var w := size.x
	var h := size.y
	_floor_base(Color("#b98552"), 22)
	# Sàn gỗ.
	var y := 14.0
	var row := 0
	while y < h - 14:
		draw_line(Vector2(14, y), Vector2(w - 14, y), Color("#9a6a3d"), 2.0)
		var x := 14.0 + (row % 3) * 40.0 + 50.0
		while x < w - 20:
			draw_line(Vector2(x, y), Vector2(x, minf(y + 26, h - 14)), Color("#9a6a3d"), 2.0)
			x += 120.0
		y += 26.0
		row += 1
	_walls(Color("#efe4d0"), 16.0, w * 0.5)
	# Cửa sổ trên tường sau.
	for x: float in [0.1, 0.68]:
		_box(Rect2(w * x, 2, w * 0.22, 14), Color("#9fd0ea"), 3, 2)
	# Thảm và bàn làm việc.
	_box(Rect2(w * 0.24, h * 0.27, w * 0.52, h * 0.52), Color("#8d3b3b"), 10)
	_box(Rect2(w * 0.28, h * 0.31, w * 0.44, h * 0.44), Color("#a94c46"), 6)
	_chair(Vector2(w * 0.5, h * 0.37), Color("#2f3440"))
	_shadow(Rect2(w * 0.29, h * 0.45, w * 0.42, h * 0.19), 8)
	_box(Rect2(w * 0.29, h * 0.45, w * 0.42, h * 0.19), Color("#6e4426"), 8, 3)
	_box(Rect2(w * 0.42, h * 0.465, w * 0.16, h * 0.045), Color("#1d222b"), 3)
	_box(Rect2(w * 0.43, h * 0.53, w * 0.14, h * 0.04), Color("#cfd3d9"), 3)
	_box(Rect2(w * 0.32, h * 0.49, w * 0.08, h * 0.11), Color("#f7f5ee"), 2, 1)
	draw_circle(Vector2(w * 0.65, h * 0.55), 11, Color("#f2f2f2"))
	draw_circle(Vector2(w * 0.65, h * 0.55), 7, Color("#6b3f24"))
	for x: float in [0.38, 0.62]:
		_chair(Vector2(w * x, h * 0.74), Color("#c9a15c"))
	# Sofa khách, tủ hồ sơ, chậu cây.
	_box(Rect2(w * 0.05, h * 0.38, w * 0.13, h * 0.42), Color("#2f5d74"), 12, 3)
	for i in 3:
		_box(Rect2(w * 0.09, h * (0.40 + i * 0.13), w * 0.08, h * 0.115), Color("#47809c"), 8)
	for i in 3:
		var cab := Rect2(w * 0.83, h * (0.3 + i * 0.12), w * 0.12, h * 0.11)
		_box(cab, Color("#9aa3ad"), 4, 3)
		draw_line(cab.get_center() - Vector2(9, 0), cab.get_center() + Vector2(9, 0),
				Color("#4a525c"), 4.0)
	_plant(Vector2(w * 0.12, h * 0.17), 24)
	_plant(Vector2(w * 0.88, h * 0.8), 28)


func _garage() -> void:
	var w := size.x
	var h := size.y
	_floor_base(Color("#a7abae"), 22)
	_speckles(Rect2(14, 50, w - 28, h - 64), 360, Color("#8d9195"), Color("#bcc0c3"))
	for x: float in [0.34, 0.66]:
		draw_line(Vector2(w * x, 50), Vector2(w * x, h - 14), Color("#8b8f93"), 2.0)
	draw_line(Vector2(14, h * 0.55), Vector2(w - 14, h * 0.55), Color("#8b8f93"), 2.0)
	for i in 7:
		var at := _random_point(Rect2(w * 0.15, h * 0.25, w * 0.7, h * 0.6))
		for j in 3:
			draw_circle(at + Vector2(j * 9, j * 5), _rng.randf_range(7, 17), Color(0.1, 0.09, 0.07, 0.14))
	_walls(Color("#d96f32"), 16.0, w * 0.82)
	# Tường sau bằng tôn.
	draw_rect(Rect2(14, 10, w - 28, 40), Color("#5d6b78"))
	var x := 22.0
	while x < w - 20:
		draw_line(Vector2(x, 10), Vector2(x, 50), Color("#4b5763"), 6.0)
		x += 20.0
	draw_rect(Rect2(14, 50, w - 28, 7), Color(0, 0, 0, 0.18))
	# Tủ đồ nghề bên trái.
	for i in 2:
		var cab := Rect2(18, h * (0.17 + i * 0.23), w * 0.085, h * 0.2)
		_shadow(cab, 6)
		_box(cab, Color("#c83a34"), 6, 3)
		for d in 4:
			var dy := cab.position.y + cab.size.y * (0.2 + d * 0.2)
			draw_line(Vector2(cab.position.x + 8, dy), Vector2(cab.end.x - 8, dy),
					Color("#e8e8e8"), 3.0)
	# Cờ lê treo, máy nén khí.
	_box(Rect2(20, h * 0.65, w * 0.08, h * 0.13), Color("#2f77a8"), 18, 3)
	draw_circle(Vector2(20 + w * 0.04, h * 0.67), 9, Color("#d9dde2"))
	_wrench(Vector2(24, h * 0.84), Vector2(24 + w * 0.07, h * 0.9))
	# Chồng lốp và thùng dầu bên phải.
	for at: Vector2 in [Vector2(w - 44, h * 0.2), Vector2(w - 50, h * 0.33), Vector2(w - 38, h * 0.45)]:
		_tire(at, 30)
	for at: Vector2 in [Vector2(w - 40, h * 0.67), Vector2(w - 44, h * 0.8)]:
		draw_circle(at + Vector2(4, 6), 27, Color(0, 0, 0, 0.25))
		draw_circle(at, 27, Color("#2d6a4f"))
		draw_arc(at, 20, 0, TAU, 24, Color("#1b4433"), 3.0, true)
		draw_circle(at + Vector2(9, -8), 5, Color("#c9ced4"))
	# Vạch cảnh báo vàng đen ở cửa vào.
	var stripe := Rect2(w * 0.16, h - 28, w * 0.62, 16)
	draw_rect(stripe, Color("#f2c230"))
	var s := stripe.position.x
	while s < stripe.end.x - 24:
		draw_colored_polygon(PackedVector2Array([Vector2(s, stripe.end.y),
				Vector2(s + 14, stripe.position.y), Vector2(s + 26, stripe.position.y),
				Vector2(s + 12, stripe.end.y)]), Color("#26262a"))
		s += 28.0


func _showroom() -> void:
	var w := size.x
	var h := size.y
	_floor_base(tint, 26)
	var tile := Vector2(104, 104) if indoor else Vector2(62, 42)
	var grout := tint.darkened(0.14)
	var row := 0
	var y := 12.0
	while y < h - 12:
		var x := 12.0 - (0.0 if indoor else (row % 2) * tile.x / 2.0)
		while x < w - 12:
			var cell := Rect2(x, y, tile.x, tile.y).intersection(Rect2(12, 12, w - 24, h - 24))
			if cell.size.x > 4 and cell.size.y > 4:
				var shade := _rng.randf_range(-0.045, 0.045)
				draw_rect(cell.grow(-1), tint.lightened(shade) if shade > 0 else tint.darkened(-shade))
				draw_rect(cell, grout, false, 1.5)
			x += tile.x
		y += tile.y
		row += 1
	if indoor:
		# Ánh phản chiếu trên nền bóng và vách kính.
		for x: float in [0.14, 0.5, 0.82]:
			draw_colored_polygon(PackedVector2Array([Vector2(w * x, 14), Vector2(w * x + 60, 14),
					Vector2(w * x - 90, h - 14), Vector2(w * x - 130, h - 14)]), Color(1, 1, 1, 0.16))
		for side: float in [4.0, w - 22.0]:
			draw_rect(Rect2(side, 12, 18, h - 24), Color(0.6, 0.85, 0.95, 0.7))
			var gy := 12.0
			while gy < h - 12:
				draw_line(Vector2(side, gy), Vector2(side + 18, gy), Color("#5d6b78"), 3.0)
				gy += 90.0
		draw_rect(Rect2(4, 4, w - 8, h - 8), Color("#5d6b78"), false, 6.0)
	else:
		# Hàng rào cọc xích hai bên.
		for side: float in [14.0, w - 14.0]:
			draw_line(Vector2(side, 20), Vector2(side, h - 20), Color("#7d848c"), 3.0)
			var py := 24.0
			while py < h - 16:
				draw_circle(Vector2(side + 3, py + 4), 8, Color(0, 0, 0, 0.2))
				draw_circle(Vector2(side, py), 8, Color("#d94a3d"))
				draw_circle(Vector2(side, py), 4, Color("#f4f4f4"))
				py += 74.0
	_bunting(Vector2(18, 54), Vector2(w - 18, 54))
	for corner: Vector2 in [Vector2(46, 92), Vector2(w - 46, 92), Vector2(46, h - 46),
			Vector2(w - 46, h - 46)]:
		_planter(corner)


func _parking() -> void:
	var w := size.x
	var h := size.y
	_floor_base(Color("#85898f"), 18)
	_speckles(Rect2(10, 10, w - 20, h - 20), 380, Color("#74787e"), Color("#9a9ea4"))
	var x := w * 0.05
	while x < w * 0.97:
		draw_line(Vector2(x, 14), Vector2(x, h * 0.6), Color(1, 1, 1, 0.7), 5.0)
		if x + w * 0.1 < w:
			_box(Rect2(x + w * 0.025, 18, w * 0.065, 12), Color("#e3b62f"), 5)
		x += w * 0.115
	_box(Rect2(10, h - 30, w - 20, 22), Color("#bfc3c8"), 6)


func _road() -> void:
	var w := size.x
	var h := size.y
	draw_rect(Rect2(0, 0, w, h), Color("#44474d"))
	_speckles(Rect2(0, 0, w, h), 520, Color("#393c42"), Color("#54575e"))
	for y: float in [0.0, h - 14.0]:
		draw_rect(Rect2(0, y, w, 14), Color("#c6c9cd"))
		var x := 0.0
		while x < w:
			draw_line(Vector2(x, y), Vector2(x, y + 14), Color("#92969c"), 3.0)
			x += 64.0
	draw_line(Vector2(0, 24), Vector2(w, 24), Color("#e8b92e"), 4.0)
	draw_line(Vector2(0, h - 24), Vector2(w, h - 24), Color(1, 1, 1, 0.55), 4.0)
	draw_circle(Vector2(w * 0.78, h * 0.7), 17, Color("#2e3035"))
	draw_arc(Vector2(w * 0.78, h * 0.7), 12, 0, TAU, 20, Color("#5b5f66"), 3.0, true)


# --- Đồ vật ---

func _random_point(rect: Rect2) -> Vector2:
	return rect.position + Vector2(_rng.randf(), _rng.randf()) * rect.size


func _box(rect: Rect2, fill: Color, radius: int, outline: int = 0) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.set_corner_radius_all(radius)
	if outline > 0:
		style.set_border_width_all(outline)
		style.border_color = fill.darkened(0.55)
	draw_style_box(style, rect)


func _shadow(rect: Rect2, radius: int) -> void:
	_box(Rect2(rect.position + Vector2(6, 9), rect.size), Color(0, 0, 0, 0.22), radius)


func _floor_base(fill: Color, radius: int) -> void:
	_shadow(Rect2(Vector2.ZERO, size), radius)
	_box(Rect2(Vector2.ZERO, size), fill, radius)


func _speckles(rect: Rect2, count: int, dark: Color, light: Color) -> void:
	for i in count:
		draw_circle(_random_point(rect), _rng.randf_range(1.0, 2.6), dark if i % 2 == 0 else light)


## Tường trái, phải, sau và trước (chừa cửa rộng `door` ở giữa).
func _walls(fill: Color, thickness: float, door: float) -> void:
	var w := size.x
	var h := size.y
	var side := (w - door) / 2.0
	for wall: Rect2 in [Rect2(0, 0, w, thickness), Rect2(0, 0, thickness, h),
			Rect2(w - thickness, 0, thickness, h), Rect2(0, h - thickness, side, thickness),
			Rect2(w - side, h - thickness, side, thickness)]:
		_box(wall, fill, 6, 2)


func _chair(at: Vector2, fill: Color) -> void:
	draw_circle(at + Vector2(4, 6), 22, Color(0, 0, 0, 0.22))
	draw_circle(at, 21, fill)
	draw_arc(at, 19, PI * 1.1, PI * 1.9, 16, fill.darkened(0.4), 9.0, true)
	draw_circle(at + Vector2(0, 3), 11, fill.lightened(0.18))


func _plant(at: Vector2, radius: float) -> void:
	draw_circle(at + Vector2(4, 6), radius, Color(0, 0, 0, 0.22))
	draw_circle(at, radius * 0.72, Color("#b5653a"))
	for i in 9:
		var leaf := at + Vector2.from_angle(i * TAU / 9.0) * radius * 0.62
		draw_circle(leaf, radius * 0.4, Color("#3f8f46" if i % 2 == 0 else "#57a854"))
	draw_circle(at, radius * 0.4, Color("#6bbd62"))


func _planter(at: Vector2) -> void:
	var rect := Rect2(at - Vector2(28, 28), Vector2(56, 56))
	_shadow(rect, 10)
	_box(rect, Color("#b9b3a6"), 10, 3)
	_plant(at, 24)


func _tree(at: Vector2, radius: float) -> void:
	draw_circle(at + Vector2(radius * 0.3, radius * 0.4), radius, Color(0, 0, 0, 0.22))
	for i in 8:
		draw_circle(at + Vector2.from_angle(i * TAU / 8.0) * radius * 0.6, radius * 0.52,
				Color("#3a7d35"))
	draw_circle(at, radius * 0.75, Color("#4b9640"))
	draw_circle(at - Vector2(radius, radius) * 0.22, radius * 0.45, Color("#6bb455"))


func _tire(at: Vector2, radius: float) -> void:
	draw_circle(at + Vector2(5, 7), radius, Color(0, 0, 0, 0.25))
	draw_circle(at, radius, Color("#232327"))
	draw_arc(at, radius * 0.78, 0, TAU, 28, Color("#3d3d44"), 4.0, true)
	draw_circle(at, radius * 0.45, Color("#b9bec6"))
	draw_circle(at, radius * 0.16, Color("#4a4e55"))


func _wrench(from: Vector2, to: Vector2) -> void:
	draw_line(from, to, Color("#5c636d"), 11.0, true)
	draw_line(from, to, Color("#cdd2d8"), 6.0, true)
	for end: Vector2 in [from, to]:
		draw_circle(end, 10, Color("#cdd2d8"))
		draw_circle(end, 4, Color("#5c636d"))


## Dây cờ đuôi nheo giăng ngang sân.
func _bunting(from: Vector2, to: Vector2) -> void:
	const FLAGS: Array[Color] = [Color("#e5484d"), Color("#f7b32b"), Color("#2e8bd0"),
			Color("#3fa55b")]
	const SPANS := 3
	for span in SPANS:
		var a := from.lerp(to, span / float(SPANS))
		var b := from.lerp(to, (span + 1) / float(SPANS))
		var points := PackedVector2Array()
		for i in 11:
			var t := i / 10.0
			points.append(a.lerp(b, t) + Vector2(0, sin(t * PI) * 16.0))
		draw_polyline(points, Color("#4a4038"), 2.0, true)
		for i in range(1, 10):
			var top := points[i]
			draw_colored_polygon(PackedVector2Array([top + Vector2(-9, 0), top + Vector2(9, 0),
					top + Vector2(0, 20)]), FLAGS[(i + span) % FLAGS.size()])


## Biển tên salon cắm ngoài vườn.
func _signboard(rect: Rect2) -> void:
	for x: float in [0.2, 0.8]:
		draw_line(Vector2(rect.position.x + rect.size.x * x, rect.end.y - 4),
				Vector2(rect.position.x + rect.size.x * x, rect.end.y + 22), Color("#5b4630"), 7.0)
	_shadow(rect, 8)
	_box(rect, Color("#b3352f"), 8, 4)
	var font := ThemeDB.fallback_font
	for i in 2:
		draw_string(font, rect.position + Vector2(0, 26 + i * 26),
				["SALON", "XE CŨ"][i], HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 25,
				Color("#fff3c4"))
