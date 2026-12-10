class_name Shopper
extends RefCounted
## Một khách trong salon: đi theo kế hoạch gồm các bước đi bộ và đứng làm gì đó.

var look: Dictionary
var pos := Vector2.ZERO
var speed := 90.0
var phase := 0.0
var clock := 0.0
## Tư thế và hướng nhìn hiện tại, PersonArt đọc để vẽ.
var pose := "stand"
var view := "side"
var facing := 1.0
## Biểu tượng trên đầu: "", "?", "!", "heart", "dots".
var bubble := ""
## Chỗ xem xe đang giữ, để hai khách không đứng chồng lên nhau.
var spot := Vector2.INF
## Còn bao lâu thì xuất hiện.
var delay := 0.0
var _steps: Array[Dictionary] = []


func go(to: Vector2) -> void:
	_steps.append({"to": to})


## Đứng `seconds` giây. `face` = -1/0/1 (0 giữ hướng cũ).
func wait(seconds: float, wait_pose: String, face: float = 0.0, icon: String = "") -> void:
	_steps.append({"time": seconds, "pose": wait_pose, "face": face, "bubble": icon})


## Bỏ kế hoạch đang làm.
func stop() -> void:
	_steps.clear()
	bubble = ""


func is_done() -> bool:
	return _steps.is_empty()


func update(delta: float) -> void:
	clock += delta
	if delay > 0.0:
		delay -= delta
		return
	if _steps.is_empty():
		return
	var step := _steps[0]
	if step.has("to"):
		_walk(step["to"], delta)
		return
	pose = step["pose"]
	view = "side"
	bubble = step["bubble"]
	if step["face"] != 0.0:
		facing = step["face"]
	step["time"] -= delta
	if step["time"] <= 0.0:
		bubble = ""
		_steps.pop_front()


func _walk(to: Vector2, delta: float) -> void:
	var offset := to - pos
	var stride := speed * delta
	if offset.length() <= stride:
		pos = to
		_steps.pop_front()
		return
	pos += offset.normalized() * stride
	pose = "walk"
	bubble = ""
	phase += stride / PersonArt.STEP_PIXELS * PI
	# Đi dọc thì thấy lưng hoặc mặt, đi ngang thì nhìn nghiêng.
	if absf(offset.y) > absf(offset.x) * 1.2:
		view = "back" if offset.y < 0.0 else "front"
	else:
		view = "side"
		facing = signf(offset.x)
