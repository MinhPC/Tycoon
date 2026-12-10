extends Control
## Salon nhìn từ trên xuống, placeholder bằng khối màu.

const HUD_SCENE := preload("res://scenes/components/hud.tscn")
const MARKET_SCENE := preload("res://scenes/market.tscn")
const GARAGE_SCENE := preload("res://scenes/garage.tscn")
const SHOWROOM_SCENE := preload("res://scenes/showroom.tscn")
const DETAIL_SCENE := preload("res://scenes/car_detail.tscn")
const SLOT_SCENE := preload("res://scenes/slot_shop.tscn")
const LEVEL_SCENE := preload("res://scenes/level_up.tscn")

## [khoá dịch, vùng theo tỉ lệ màn hình, màu]
const AREAS: Array = [
	["AREA_OFFICE", Rect2(0.04, 0.10, 0.36, 0.17), Color(0.99, 0.80, 0.35)],
	["AREA_GARAGE", Rect2(0.43, 0.10, 0.53, 0.27), Color(0.98, 0.58, 0.25)],
	["AREA_SHOWROOM", Rect2(0.04, 0.39, 0.92, 0.31), Color(0.97, 0.92, 0.78)],
	["AREA_PARKING", Rect2(0.04, 0.715, 0.92, 0.085), Color(0.72, 0.74, 0.76)],
	["AREA_ROAD", Rect2(0.0, 0.815, 1.0, 0.07), Color(0.36, 0.37, 0.41)],
]

## khoá dịch -> Label tiêu đề khu.
var _titles: Dictionary = {}
var _garage_grid: GridContainer
var _showroom_grid: GridContainer
## Nút dưới cùng, theo khoá dịch.
var _actions: HBoxContainer
var _buttons: Dictionary = {}
var _world: Control
var _showroom_style: StyleBoxFlat


func _ready() -> void:
	var ground := ColorRect.new()
	ground.color = Color(0.48, 0.80, 0.36)
	ground.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(ground)

	for area: Array in AREAS:
		_add_area(area[0], area[1], area[2])
	_garage_grid = _add_grid(Rect2(0.43, 0.13, 0.53, 0.235), 3)
	_showroom_grid = _add_grid(Rect2(0.04, 0.42, 0.92, 0.275), 4)

	_world = Control.new()
	_world.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_world.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_world)

	_actions = HBoxContainer.new()
	_actions.add_theme_constant_override("separation", 10)
	_place(_actions, Rect2(0.015, 0.9, 0.97, 0.08))
	add_child(_actions)
	_add_action_button("MAIN_MARKET", MARKET_SCENE)
	_add_action_button("MAIN_GARAGE", GARAGE_SCENE)
	_add_action_button("MAIN_SHOWROOM", SHOWROOM_SCENE)

	add_child(HUD_SCENE.instantiate())

	EventBus.cars_changed.connect(_refresh)
	EventBus.state_loaded.connect(_refresh)
	EventBus.offer_received.connect(func(_uid: String) -> void: _refresh())
	EventBus.repair_done.connect(_on_repair_done)
	EventBus.car_sold.connect(_on_car_sold)
	EventBus.level_up.connect(_on_level_up)
	_refresh()


func _add_area(key: String, rect: Rect2, color: Color) -> void:
	var block := Panel.new()
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(0 if key == "AREA_ROAD" else 28)
	style.shadow_color = Color(0, 0, 0, 0.22)
	style.shadow_size = 0 if key == "AREA_ROAD" else 10
	style.shadow_offset = Vector2(0, 8)
	block.add_theme_stylebox_override("panel", style)
	if key == "AREA_SHOWROOM":
		_showroom_style = style
	_place(block, rect)
	add_child(block)
	var label := Label.new()
	label.text = tr(key)
	label.theme_type_variation = &"HudLabel"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER \
			if key in ["AREA_OFFICE", "AREA_PARKING", "AREA_ROAD"] else VERTICAL_ALIGNMENT_TOP
	block.add_child(label)
	_titles[key] = label


func _add_grid(rect: Rect2, columns: int) -> GridContainer:
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(center, rect)
	add_child(center)
	var grid := GridContainer.new()
	grid.columns = columns
	grid.add_theme_constant_override("h_separation", 22)
	grid.add_theme_constant_override("v_separation", 16)
	center.add_child(grid)
	return grid


func _add_action_button(key: String, scene: PackedScene) -> void:
	var button := UIKit.button(_actions, tr(key), func() -> void: UIManager.open(scene), 0)
	button.add_theme_font_size_override("font_size", 32)
	_buttons[key] = button


func _refresh() -> void:
	var data := GameState.data
	_fill_grid(_garage_grid, CarInstance.State.IN_GARAGE, "garage", data.garage_slots,
			Vector2(130, 205))
	_fill_grid(_showroom_grid, CarInstance.State.IN_SHOWROOM, "showroom", data.showroom_slots,
			Vector2(190, 235))
	_titles["AREA_GARAGE"].text = "%s %d/%d" % [tr("AREA_GARAGE"),
			MarketSystem.count_in_state(data, CarInstance.State.IN_GARAGE), data.garage_slots]
	var zone := ProgressionSystem.zone(data.level, Economy.balance)
	_showroom_style.bg_color = Color(zone["color"])
	_titles["AREA_SHOWROOM"].text = "%s %d/%d" % [tr(zone["name"]),
			MarketSystem.count_in_state(data, CarInstance.State.IN_SHOWROOM), data.showroom_slots]


func _fill_grid(grid: GridContainer, state: CarInstance.State, kind: String, slots: int,
		slot_size: Vector2) -> void:
	UIKit.clear(grid)
	var used := 0
	for car: CarInstance in GameState.data.cars:
		if car.state != state:
			continue
		var paint := Economy.model_of(car).colors[car.color_index]
		var slot := SalonSlot.with_car(car, paint, slot_size)
		slot.has_offer = car.offer > 0
		var uid := car.uid
		slot.pressed.connect(func() -> void: UIManager.open(DETAIL_SCENE,
				func(popup: Control) -> void: popup.uid = uid))
		grid.add_child(slot)
		used += 1
	for i in range(used, slots):
		grid.add_child(SalonSlot.create(SalonSlot.Kind.EMPTY, slot_size))
	_add_locked_slot(grid, kind, slot_size)


## Ô che sương cho slot kế tiếp, chạm để xem giá mở.
func _add_locked_slot(grid: GridContainer, kind: String, slot_size: Vector2) -> void:
	var offer := Economy.slot_offer(kind)
	if offer["maxed"]:
		return
	var slot := SalonSlot.create(SalonSlot.Kind.LOCKED, slot_size)
	var label := UIKit.label(slot, tr("SLOT_LOCKED") % MoneyFormat.short(offer["cost"]), 28, true)
	label.theme_type_variation = &"HudLabel"
	label.add_theme_font_size_override("font_size", 28)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	slot.pressed.connect(func() -> void: UIManager.open(SLOT_SCENE,
			func(popup: Control) -> void: popup.kind = kind))
	grid.add_child(slot)


func _on_level_up(level: int) -> void:
	AudioManager.play("level")
	UIManager.open(LEVEL_SCENE, func(popup: Control) -> void: popup.level = level)
	_refresh()

func _on_repair_done(uid: String, part: String) -> void:
	var car := RepairSystem.find_car(GameState.data, uid)
	if car == null:
		return
	AudioManager.play("repair")
	AudioManager.vibrate()
	UIManager.burst(UIManager.screen_point(0.7, 0.25), Color(1.0, 0.95, 0.5), 30)
	UIManager.toast(tr("MSG_REPAIR_DONE") % [
			Economy.model_of(car).full_name(), tr("PART_" + part.to_upper())])


func _on_car_sold(_uid: String, price: int) -> void:
	AudioManager.play("cash")
	AudioManager.vibrate(60)
	UIManager.float_money(price)
	UIManager.burst(UIManager.screen_point(0.5, 0.55), Color(0.35, 0.85, 0.35), 60)
	UIManager.toast(tr("MSG_SOLD") % MoneyFormat.short(price))
	_drive_away()


## Xe vừa bán chạy ra khỏi salon theo đường.
func _drive_away() -> void:
	var colors: Array[Color] = Economy.models.values()[0].colors
	var sprite := CarSprite.create(colors.pick_random(), Vector2(100, 200))
	sprite.pivot_offset = Vector2(50, 100)
	sprite.rotation = PI / 2.0
	var screen := get_viewport_rect().size
	sprite.position = Vector2(screen.x * 0.3, screen.y * 0.85 - 100)
	_world.add_child(sprite)
	var tween := sprite.create_tween()
	tween.tween_property(sprite, "position:x", screen.x + 200, 1.3) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(sprite.queue_free)


## Đặt control theo tỉ lệ để co giãn với mọi màn hình (aspect expand).
func _place(control: Control, rect: Rect2) -> void:
	control.anchor_left = rect.position.x
	control.anchor_top = rect.position.y
	control.anchor_right = rect.end.x
	control.anchor_bottom = rect.end.y
