class_name CarDrive
extends Control
## Xe tự chạy trong salon: từ đường vào chỗ đỗ, hoặc từ khu này sang khu khác.
## Đang mở bảng thì đứng chờ, đóng bảng mới chạy để người chơi nhìn thấy.

signal arrived

const SPEED := 800.0
const MIN_SECONDS := 0.25
const MAX_SECONDS := 1.2
const TURN_SECONDS := 0.18

var _car: CarSprite
var _tween: Tween


## `points` là các tâm xe phải đi qua, mỗi đoạn chỉ chạy ngang hoặc dọc.
## `from_scale` là cỡ xe lúc xuất phát so với cỡ ở chỗ đến.
static func start(world: Control, car: CarSprite, points: Array[Vector2], from_scale: float,
		delay: float) -> CarDrive:
	var drive := CarDrive.new()
	drive.mouse_filter = Control.MOUSE_FILTER_IGNORE
	world.add_child(drive)
	drive._car = car
	car.size = car.custom_minimum_size
	car.pivot_offset = car.size / 2.0
	car.position = points[0] - car.pivot_offset
	car.scale = Vector2.ONE * from_scale
	car.rotation = _heading(points[1] - points[0])
	drive.add_child(car)
	drive._run(points, delay)
	return drive


## Chạy ngang thì quay đầu theo hướng đi; chạy dọc thì đầu hướng lên (đi xuống là lùi).
static func _heading(offset: Vector2) -> float:
	if absf(offset.x) <= absf(offset.y):
		return 0.0
	return PI / 2.0 if offset.x > 0.0 else -PI / 2.0


func _run(points: Array[Vector2], delay: float) -> void:
	_tween = create_tween()
	_tween.tween_interval(delay)
	var facing := _car.rotation
	for i in range(1, points.size()):
		var offset := points[i] - points[i - 1]
		if offset.length() < 1.0:
			continue
		var heading := _heading(offset)
		if not is_equal_approx(heading, facing):
			_tween.tween_property(_car, "rotation", heading, TURN_SECONDS)
			facing = heading
		var seconds := clampf(offset.length() / SPEED, MIN_SECONDS, MAX_SECONDS)
		_tween.tween_property(_car, "position", points[i] - _car.pivot_offset, seconds) \
				.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		if i == points.size() - 1:
			_tween.parallel().tween_property(_car, "scale", Vector2.ONE, seconds)
	if not is_zero_approx(facing):
		_tween.tween_property(_car, "rotation", 0.0, TURN_SECONDS)
	_tween.tween_callback(_finish)
	_process(0.0)


func _process(_delta: float) -> void:
	if not _tween.is_valid():
		return
	if UIManager.has_popup():
		_tween.pause()
	elif not _tween.is_running():
		_tween.play()


func _finish() -> void:
	arrived.emit()
	queue_free()
