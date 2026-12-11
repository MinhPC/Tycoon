class_name DriveOut
extends Control
## Cảnh giao xe: người mua đi tới chiếc xe, lên xe, lùi ra đường rồi lái đi.

const WALK_SECONDS := 0.8
const REVERSE_SECONDS := 0.9
const TURN_SECONDS := 0.35
const LEAVE_SECONDS := 0.9
## Tổng thời gian cảnh, để popup lên cấp chờ xem xong.
const TOTAL_SECONDS := WALK_SECONDS + REVERSE_SECONDS + TURN_SECONDS + LEAVE_SECONDS
## Xe ra tới đường thì thu nhỏ cho hợp với xe đang chạy trên đường.
const ROAD_SCALE := Vector2(0.7, 0.7)

var _car: CarSprite
var _buyer := Shopper.new()
var _road_y := 0.0


## `car` là hình xe đang đỗ trong ô, được chuyển sang cảnh này và giữ nguyên chỗ.
static func start(world: Control, car: CarSprite, road_y: float) -> void:
	var scene := DriveOut.new()
	scene.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scene._car = car
	scene._road_y = road_y
	world.add_child(scene)
	car.reparent(scene)
	scene._begin()


## Chạy sau khi xe đã chuyển sang, để toạ độ xe là toạ độ của cảnh.
func _begin() -> void:
	var door := _car.position + _car.size * Vector2(0.05, 0.6)
	_buyer.look = PersonArt.random_look(randi() % PersonArt.STYLES.size())
	_buyer.pos = door + Vector2(-90, 110)
	_buyer.speed = _buyer.pos.distance_to(door) / WALK_SECONDS
	_buyer.go(door)
	_drive()


func _process(delta: float) -> void:
	_buyer.update(delta)
	queue_redraw()


func _draw() -> void:
	# Tới cửa xe là người mua đã ngồi vào trong.
	if not _buyer.is_done():
		PersonArt.draw(self, _buyer)


func _drive() -> void:
	_car.pivot_offset = _car.size / 2.0
	var road := _road_y - _car.size.y / 2.0
	var tween := create_tween()
	tween.tween_interval(WALK_SECONDS)
	tween.tween_property(_car, "position:y", road, REVERSE_SECONDS) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.parallel().tween_property(_car, "scale", ROAD_SCALE, REVERSE_SECONDS)
	tween.tween_property(_car, "rotation", PI / 2.0, TURN_SECONDS)
	tween.tween_property(_car, "position:x", get_viewport_rect().size.x + _car.size.y,
			LEAVE_SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(queue_free)
