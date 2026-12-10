extends Control
## Salon nhìn từ trên xuống, placeholder bằng khối màu.

const HUD_SCENE := preload("res://scenes/components/hud.tscn")

const MARKET_SCENE := preload("res://scenes/market.tscn")
const GARAGE_SCENE := preload("res://scenes/garage.tscn")

## [khoá dịch, vùng theo tỉ lệ màn hình, màu]
const AREAS: Array = [
	["AREA_OFFICE", Rect2(0.04, 0.11, 0.42, 0.14), Color(0.99, 0.80, 0.35)],
	["AREA_GARAGE", Rect2(0.50, 0.11, 0.46, 0.22), Color(0.98, 0.58, 0.25)],
	["AREA_SHOWROOM", Rect2(0.04, 0.36, 0.92, 0.28), Color(0.97, 0.92, 0.78)],
	["AREA_PARKING", Rect2(0.04, 0.66, 0.92, 0.13), Color(0.72, 0.74, 0.76)],
	["AREA_ROAD", Rect2(0.0, 0.81, 1.0, 0.07), Color(0.36, 0.37, 0.41)],
]

var _garage_label: Label
var _garage_cars: HBoxContainer


func _ready() -> void:
	var ground := ColorRect.new()
	ground.color = Color(0.48, 0.80, 0.36)
	ground.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(ground)

	for area: Array in AREAS:
		_add_area(tr(area[0]), area[1], area[2])

	_add_garage_cars()
	_add_action_button("MAIN_MARKET", MARKET_SCENE, Rect2(0.05, 0.9, 0.43, 0.075))
	_add_action_button("MAIN_GARAGE", GARAGE_SCENE, Rect2(0.52, 0.9, 0.43, 0.075))

	var hud: Control = HUD_SCENE.instantiate()
	add_child(hud)

	EventBus.cars_changed.connect(_refresh_garage)
	EventBus.state_loaded.connect(_refresh_garage)
	EventBus.repair_done.connect(_on_repair_done)
	_refresh_garage()


func _add_area(title: String, rect: Rect2, color: Color) -> void:
	var block := ColorRect.new()
	block.color = color
	_place(block, rect)
	add_child(block)
	var label := Label.new()
	label.text = title
	label.theme_type_variation = &"HudLabel"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	block.add_child(label)
	if title == tr("AREA_GARAGE"):
		label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		_garage_label = label


func _add_action_button(key: String, scene: PackedScene, rect: Rect2) -> void:
	var button := Button.new()
	button.text = tr(key)
	_place(button, rect)
	button.pressed.connect(func() -> void: UIManager.open(scene))
	add_child(button)


func _add_garage_cars() -> void:
	_garage_cars = HBoxContainer.new()
	_garage_cars.alignment = BoxContainer.ALIGNMENT_CENTER
	_garage_cars.add_theme_constant_override("separation", 30)
	_place(_garage_cars, Rect2(0.50, 0.15, 0.46, 0.17))
	add_child(_garage_cars)


func _refresh_garage() -> void:
	for child in _garage_cars.get_children():
		child.queue_free()
	for car: CarInstance in GameState.data.cars:
		if car.state == CarInstance.State.IN_GARAGE:
			var color := Economy.model_of(car).colors[car.color_index]
			_garage_cars.add_child(CarSprite.for_car(car, color, Vector2(110, 220)))
	_garage_label.text = "%s %d/%d" % [tr("AREA_GARAGE"),
			MarketSystem.count_in_state(GameState.data, CarInstance.State.IN_GARAGE),
			GameState.data.garage_slots]


func _on_repair_done(uid: String, part: String) -> void:
	var car := RepairSystem.find_car(GameState.data, uid)
	if car == null:
		return
	AudioManager.vibrate()
	UIManager.toast(tr("MSG_REPAIR_DONE") % [
			Economy.model_of(car).full_name(), tr("PART_" + part.to_upper())])


## Đặt control theo tỉ lệ để co giãn với mọi màn hình (aspect expand).
func _place(control: Control, rect: Rect2) -> void:
	control.anchor_left = rect.position.x
	control.anchor_top = rect.position.y
	control.anchor_right = rect.end.x
	control.anchor_bottom = rect.end.y
