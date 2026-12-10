class_name Ambient
extends Control
## Cảnh sống động: khách vào xem xe rồi về, xe chạy ngang đường.

const SHOPPERS := 4
## Theo tỉ lệ màn hình: vỉa hè khách ra vào và lối đi trong sàn trưng bày.
const SIDEWALK_Y := 0.772
const AISLE_Y := 0.678
const SHOWROOM := Rect2(0.1, 0.52, 0.8, 0.15)
const ROAD_Y := 0.85
const CAR_COLORS: Array[Color] = [Color("#e53935"), Color("#1e88e5"), Color("#8e24aa"),
		Color("#43a047")]

## Trả về xe đang trưng bày: [{"center": Vector2, "offer": bool}], toạ độ trong control này.
var car_spots := Callable()

var _shoppers: Array[Shopper] = []
var _spawned := 0
## Chờ vài khung hình cho lưới xe xếp chỗ xong rồi mới cho khách lên đường đi.
var _warmup := 3
var _car_x := -300.0
var _car_color := Color("#fdd835")
var _car: CarSprite


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_car = CarSprite.create(_car_color, Vector2(70, 140))
	_car.pivot_offset = Vector2(35, 70)
	_car.rotation = -PI / 2.0
	add_child(_car)


func _process(delta: float) -> void:
	if _warmup > 0 or size.x <= 0.0:
		_warmup -= 1
		return
	while _shoppers.size() < SHOPPERS:
		_shoppers.append(_new_shopper(_shoppers.size() * 3.0))
	for i in _shoppers.size():
		_shoppers[i].update(delta)
		if _shoppers[i].is_done():
			_shoppers[i] = _new_shopper(randf_range(1.0, 6.0))
	_car_x -= 260.0 * delta
	if _car_x < -300.0:
		_car_x = size.x + randf_range(200.0, 1400.0)
		_car.color = CAR_COLORS.pick_random()
		_car.queue_redraw()
	_car.position = Vector2(_car_x, size.y * ROAD_Y - 85.0)
	queue_redraw()


## Khách mới đi từ mép màn hình vào, xem vài xe (hoặc chỉ đi ngang) rồi về.
func _new_shopper(delay: float) -> Shopper:
	var shopper := Shopper.new()
	shopper.look = PersonArt.random_look(_spawned)
	_spawned += 1
	shopper.delay = delay
	shopper.speed = randf_range(70.0, 115.0)
	var sidewalk := size.y * SIDEWALK_Y + randf_range(-12.0, 18.0)
	var aisle := size.y * AISLE_Y + randf_range(-6.0, 10.0)
	var from_left := randf() < 0.5
	shopper.pos = Vector2(-60.0 if from_left else size.x + 60.0, sidewalk)

	if randf() < 0.2:
		# Người qua đường, thỉnh thoảng dừng nghe điện thoại.
		var stop := size.x * randf_range(0.2, 0.8)
		shopper.go(Vector2(stop, sidewalk))
		shopper.wait(randf_range(2.0, 5.0), "phone")
		shopper.go(Vector2(size.x + 60.0 if from_left else -60.0, sidewalk))
		return shopper

	var last := shopper.pos
	for spot: Dictionary in _pick_spots(randi_range(1, 3)):
		var at: Vector2 = spot["at"]
		if last.y > aisle:
			shopper.go(Vector2(at.x, sidewalk))
		else:
			shopper.go(Vector2(last.x, aisle))
			shopper.go(Vector2(at.x, aisle))
		shopper.go(at)
		_look_around(shopper, spot)
		shopper.spot = at
		last = at
	shopper.go(Vector2(last.x, aisle))
	shopper.go(Vector2(last.x, sidewalk))
	shopper.go(Vector2(-60.0 if randf() < 0.5 else size.x + 60.0, sidewalk))
	return shopper


## Ngắm xe, nghĩ, rồi phản ứng.
func _look_around(shopper: Shopper, spot: Dictionary) -> void:
	var face: float = spot["face"]
	if face == 0.0:
		# Sàn chưa có xe: đứng ngó quanh.
		shopper.wait(randf_range(1.0, 2.5), "stand", [-1.0, 1.0].pick_random())
		return
	shopper.wait(randf_range(1.0, 2.0), "stand", face)
	shopper.wait(randf_range(1.8, 3.5), "think", face, "?")
	if spot["offer"] or randf() < 0.4:
		shopper.wait(randf_range(1.5, 2.5), "point", face, "heart")
	elif randf() < 0.5:
		shopper.wait(randf_range(1.5, 3.0), "phone", face, "dots")
	else:
		shopper.wait(randf_range(0.6, 1.2), "stand", face)


## Chỗ đứng cạnh các xe, ưu tiên xe đang được trả giá, bỏ chỗ đã có người.
func _pick_spots(count: int) -> Array[Dictionary]:
	var cars: Array = car_spots.call() if car_spots.is_valid() else []
	cars.shuffle()
	cars.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a["offer"] and not b["offer"])
	var spots: Array[Dictionary] = []
	for car: Dictionary in cars:
		var sides: Array = [-1.0, 1.0]
		sides.shuffle()
		for side: float in sides:
			var at: Vector2 = car["center"] + Vector2(side * 80.0, 62.0)
			if _is_free(at):
				spots.append({"at": at, "face": -side, "offer": car["offer"]})
				break
		if spots.size() >= count:
			break
	if spots.is_empty():
		spots.append({"at": size * (SHOWROOM.position + SHOWROOM.size
				* Vector2(randf(), randf())), "face": 0.0, "offer": false})
	return spots


func _is_free(at: Vector2) -> bool:
	for other in _shoppers:
		if other.spot.distance_to(at) < 55.0:
			return false
	return true


func _draw() -> void:
	# Vạch kẻ đường.
	for x in range(0, int(size.x), 140):
		draw_rect(Rect2(x, size.y * ROAD_Y - 4, 70, 8), Color(1, 1, 1, 0.5))
	# Người đứng thấp hơn vẽ sau để che người phía trên.
	var order := _shoppers.duplicate()
	order.sort_custom(func(a: Shopper, b: Shopper) -> bool: return a.pos.y < b.pos.y)
	for shopper: Shopper in order:
		if shopper.delay <= 0.0:
			PersonArt.draw(self, shopper)
