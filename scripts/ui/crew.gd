class_name Crew
extends Control
## Người làm trong salon: chủ, khách và nhân viên ở văn phòng, thợ trong gara.
## Chỉ để cảnh sống động, không ảnh hưởng kinh tế.

## Số thợ khi chưa thuê ai; mỗi cấp thợ máy thêm một người, tới tối đa.
const MECHANICS := 2
const MAX_MECHANICS := 5
const WALK_SPEED := 85.0
const UNIFORM := Color("#2f5fa8")
const UNIFORM_PANTS := Color("#27406e")

## Hai khu, cùng hệ toạ độ với control này.
var office: Control
var garage: Control
## Trả về tâm các ô xe đang sửa, toạ độ trong control này.
var repair_spots := Callable()

var _boss := Shopper.new()
var _client := Shopper.new()
var _clerk := Shopper.new()
var _mechanics: Array[Shopper] = []
var _clock := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss.look = _look("short", Color("#e9e6df"), Color("#2f3b52"), 1.05)
	_boss.view = "front"
	_boss.pose = "sit"
	_client.look = _look("long", Color("#c94f4a"), Color("#3a3a3f"), 0.96)
	_client.view = "back"
	_client.pose = "sit"
	_clerk.look = _look("long", Color("#6b5b8c"), Color("#2f3b52"), 0.96)


func _process(delta: float) -> void:
	if office.size.x <= 0.0:
		return
	_clock += delta
	_update_office(delta)
	_update_garage(delta)
	queue_redraw()


func _update_office(delta: float) -> void:
	var at := office.position
	var area := office.size
	# Chân ghế ngồi bị che, nên đặt gốc sao cho hông nằm đúng mép bàn / mặt ghế.
	_boss.pos = at + Vector2(area.x * 0.5, area.y * 0.45 + _hip(_boss))
	_client.pos = at + Vector2(area.x * 0.38, area.y * 0.74 + _hip(_client))
	# Thỉnh thoảng hai bên hiện bong bóng như đang bàn giá.
	var turn := fmod(_clock, 9.0)
	_client.bubble = "?" if turn < 2.0 else ""
	_boss.bubble = "$" if turn > 3.0 and turn < 5.0 else ""
	_boss.update(delta)
	_client.update(delta)

	var cabinet := at + Vector2(area.x * 0.78, area.y * 0.58)
	var door := at + Vector2(area.x * 0.76, area.y * 0.96)
	if _clerk.pos == Vector2.ZERO:
		_clerk.pos = door
	if _clerk.is_done():
		_clerk.go(cabinet)
		_clerk.wait(randf_range(2.0, 4.0), "work", 1.0)
		_clerk.go(door)
		_clerk.wait(randf_range(2.0, 5.0), "phone", -1.0, "dots")
	_clerk.update(delta)


func _update_garage(delta: float) -> void:
	var wanted := clampi(MECHANICS + StaffSystem.level(GameState.data, "mechanic"),
			MECHANICS, MAX_MECHANICS)
	# Chưa mở gara thì chưa có thợ.
	if not ProgressionSystem.has_garage(GameState.data):
		wanted = 0
	while _mechanics.size() < wanted:
		_mechanics.append(_new_mechanic(_mechanics.size()))
	while _mechanics.size() > wanted:
		_mechanics.pop_back()

	var jobs: Array = repair_spots.call() if repair_spots.is_valid() else []
	for i in _mechanics.size():
		var worker := _mechanics[i]
		if i < jobs.size():
			_work_on(worker, jobs[i] + Vector2(-62.0, 66.0))
		else:
			if worker.spot != Vector2.INF:
				worker.spot = Vector2.INF
				worker.stop()
			if worker.is_done():
				_wander(worker, i)
		worker.update(delta)


## Đi tới cạnh xe rồi đứng vặn ốc cho tới khi sửa xong.
func _work_on(worker: Shopper, at: Vector2) -> void:
	if worker.spot.distance_to(at) > 1.0:
		worker.spot = at
		worker.stop()
		worker.go(at)
	elif worker.is_done():
		worker.pose = "work"
		worker.view = "side"
		worker.facing = 1.0


## Thợ rảnh đi lại ở lối trên hoặc lối dưới, tránh đi xuyên dãy xe.
func _wander(worker: Shopper, index: int) -> void:
	var to := _lane_point(index)
	worker.go(to)
	worker.wait(randf_range(1.5, 4.0), ["stand", "work", "phone", "think"].pick_random(),
			[-1.0, 1.0].pick_random())


## Thợ chẵn ở lối dưới, thợ lẻ ở lối trên.
func _lane_point(index: int) -> Vector2:
	var y := garage.size.y - 28.0 if index % 2 == 0 else 180.0
	return garage.position + Vector2(garage.size.x * randf_range(0.2, 0.8),
			y + randf_range(-8.0, 8.0))


func _new_mechanic(index: int) -> Shopper:
	var worker := Shopper.new()
	worker.look = _look("cap", UNIFORM, UNIFORM_PANTS, randf_range(0.96, 1.04))
	worker.speed = WALK_SPEED
	worker.pos = _lane_point(index)
	return worker


func _look(style: String, shirt: Color, pants: Color, height: float) -> Dictionary:
	return {"style": style, "skin": PersonArt.SKINS.pick_random(), "hair": PersonArt.HAIRS[0],
			"shirt": shirt, "pants": pants, "height": height}


## Chiều cao từ chân tới hông, để đặt người ngồi.
func _hip(who: Shopper) -> float:
	return 48.0 * PersonArt.HEIGHT_SCALE * who.look["height"]


func _draw() -> void:
	# Người đứng thấp hơn vẽ sau để che người phía trên.
	var people: Array[Shopper] = [_boss, _client, _clerk]
	people.append_array(_mechanics)
	people.sort_custom(func(a: Shopper, b: Shopper) -> bool: return a.pos.y < b.pos.y)
	for who in people:
		PersonArt.draw(self, who)
