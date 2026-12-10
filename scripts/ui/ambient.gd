class_name Ambient
extends Control
## Cảnh sống động: khách chibi đi dạo ở bãi đỗ, xe chạy ngang đường.

const WALKERS := 3
const WALK_Y := 0.757
const ROAD_Y := 0.85
const SHIRTS: Array[Color] = [Color("#e53935"), Color("#1e88e5"), Color("#8e24aa"),
		Color("#43a047")]

var _walkers: Array[Dictionary] = []
var _car_x := -300.0
var _car_color := Color("#fdd835")
var _car: CarSprite


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in WALKERS:
		_walkers.append({"x": randf(), "speed": randf_range(0.03, 0.08) * [-1, 1].pick_random(),
				"shirt": SHIRTS[i % SHIRTS.size()], "phase": randf() * TAU})
	_car = CarSprite.create(_car_color, Vector2(70, 140))
	_car.pivot_offset = Vector2(35, 70)
	_car.rotation = -PI / 2.0
	add_child(_car)


func _process(delta: float) -> void:
	for walker in _walkers:
		walker["x"] += walker["speed"] * delta
		walker["phase"] += delta * 10.0
		if walker["x"] < 0.07 or walker["x"] > 0.93:
			walker["speed"] = -walker["speed"]
			walker["x"] = clampf(walker["x"], 0.07, 0.93)
	_car_x -= 260.0 * delta
	if _car_x < -300.0:
		_car_x = size.x + randf_range(200.0, 1400.0)
		_car.color = SHIRTS.pick_random()
		_car.queue_redraw()
	_car.position = Vector2(_car_x, size.y * ROAD_Y - 85.0)
	queue_redraw()


func _draw() -> void:
	# Vạch kẻ đường.
	for x in range(0, int(size.x), 140):
		draw_rect(Rect2(x, size.y * ROAD_Y - 4, 70, 8), Color(1, 1, 1, 0.5))
	for walker in _walkers:
		_draw_chibi(Vector2(walker["x"] * size.x,
				size.y * WALK_Y - absf(sin(walker["phase"])) * 8.0), walker["shirt"])


## Đầu to, thân nhỏ, viền dày.
func _draw_chibi(feet: Vector2, shirt: Color) -> void:
	var outline := Color(0.2, 0.1, 0.05)
	draw_circle(feet + Vector2(0, -26), 22, outline)
	draw_circle(feet + Vector2(0, -26), 18, shirt)
	draw_circle(feet + Vector2(0, -66), 31, outline)
	draw_circle(feet + Vector2(0, -66), 27, Color(1.0, 0.82, 0.66))
	draw_circle(feet + Vector2(0, -80), 18, Color(0.18, 0.12, 0.1))
	for x: float in [-10.0, 10.0]:
		draw_circle(feet + Vector2(x, -62), 4, outline)
