extends Control
## Salon nhìn từ trên xuống, placeholder bằng khối màu.

const HUD_SCENE := preload("res://scenes/components/hud.tscn")
const MARKET_SCENE := preload("res://scenes/market.tscn")
const GARAGE_SCENE := preload("res://scenes/garage.tscn")
const SHOWROOM_SCENE := preload("res://scenes/showroom.tscn")
const DETAIL_SCENE := preload("res://scenes/car_detail.tscn")
const SLOT_SCENE := preload("res://scenes/slot_shop.tscn")
const LEVEL_SCENE := preload("res://scenes/level_up.tscn")
const QUESTS_SCENE := preload("res://scenes/quests.tscn")
const STAFF_SCENE := preload("res://scenes/staff.tscn")
const OFFLINE_SCENE := preload("res://scenes/popup_offline.tscn")
const INBOX_SCENE := preload("res://scenes/inbox.tscn")
const JOURNEY_SCENE := preload("res://scenes/journey.tscn")

## Nút dưới cùng cần chỉ tới cho từng việc.
const ACTION_BUTTONS := {
	GuideSystem.Action.BUY: "MAIN_MARKET",
	GuideSystem.Action.REPAIR: "MAIN_GARAGE",
	GuideSystem.Action.LIST: "MAIN_GARAGE",
	GuideSystem.Action.SELL: "MAIN_SHOWROOM",
	GuideSystem.Action.REJECT: "MAIN_SHOWROOM",
	GuideSystem.Action.CLAIM: "MAIN_QUESTS",
	GuideSystem.Action.OPEN_GARAGE: "MAIN_GARAGE",
	GuideSystem.Action.BORROW: "LOAN",
}

## [khoá dịch, vùng theo tỉ lệ màn hình]
const AREAS: Array = [
	["AREA_OFFICE", Rect2(0.04, 0.10, 0.36, 0.17)],
	["AREA_GARAGE", Rect2(0.43, 0.10, 0.53, 0.27)],
	["AREA_SHOWROOM", Rect2(0.04, 0.39, 0.92, 0.31)],
	["AREA_PARKING", Rect2(0.04, 0.715, 0.92, 0.085)],
	["AREA_ROAD", Rect2(0.0, 0.815, 1.0, 0.07)],
]

## Thời gian chiếu tiền bay và pháo giấy khi bán xe (mili giây).
const SALE_EFFECT_MSEC := 1800

## khoá dịch -> Label tiêu đề khu.
var _titles: Dictionary = {}
var _garage_grid: GridContainer
var _showroom_grid: GridContainer
## Nút dưới cùng, theo khoá dịch.
var _actions: HBoxContainer
var _buttons: Dictionary = {}
var _world: Control
var _showroom_art: AreaArt
## khoá dịch -> hình nền khu.
var _blocks: Dictionary = {}
var _hint: Label
var _hint_pill: PanelContainer
var _arrow: GuideArrow
var _inbox: Button
var _loan: Button
var _level_popup: Control
## Cấp đang chờ mở bảng chúc mừng, 0 là không có.
var _pending_level := 0
var _sale_effect_until := 0
var _was_won := false


func _ready() -> void:
	var ground := AreaArt.create("GROUND")
	ground.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(ground)

	for area: Array in AREAS:
		_add_area(area[0], area[1])
	_garage_grid = _add_grid(Rect2(0.43, 0.13, 0.53, 0.235), 3)
	_showroom_grid = _add_grid(Rect2(0.04, 0.42, 0.92, 0.275), 4)

	var crew := Crew.new()
	crew.office = _blocks["AREA_OFFICE"]
	crew.garage = _blocks["AREA_GARAGE"]
	crew.repair_spots = _repairing_cars.bind(crew)
	_place(crew, Rect2(0, 0, 1, 1))
	add_child(crew)

	var ambient := Ambient.new()
	ambient.car_spots = _showroom_cars.bind(ambient)
	_place(ambient, Rect2(0, 0, 1, 1))
	add_child(ambient)

	_world = Control.new()
	_world.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_world.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_world)

	_actions = HBoxContainer.new()
	_actions.add_theme_constant_override("separation", 10)
	_place(_actions, Rect2(0.015, 0.9, 0.97, 0.08))
	add_child(_actions)
	_add_action_button("MAIN_MARKET", MARKET_SCENE)
	# Chưa có gara thì nút này dẫn tới bảng mở gara.
	_buttons["MAIN_GARAGE"] = UIKit.button(_actions, tr("MAIN_GARAGE"), _open_garage, 0)
	_buttons["MAIN_GARAGE"].add_theme_font_size_override("font_size", 28)
	_add_action_button("MAIN_SHOWROOM", SHOWROOM_SCENE)
	_add_action_button("MAIN_STAFF", STAFF_SCENE)
	_add_action_button("MAIN_QUESTS", QUESTS_SCENE)

	_inbox = UIKit.button(self, "", func() -> void: UIManager.open(INBOX_SCENE), 0)
	_inbox.add_theme_font_size_override("font_size", 32)
	_place(_inbox, Rect2(0.52, 0.72, 0.44, 0.05))
	UIKit.pulse(_inbox)

	_loan = UIKit.button(self, "", _borrow, 0)
	_loan.add_theme_font_size_override("font_size", 28)
	_place(_loan, Rect2(0.04, 0.72, 0.46, 0.05))
	_buttons["LOAN"] = _loan

	_add_hint()
	add_child(HUD_SCENE.instantiate())

	EventBus.cars_changed.connect(_refresh)
	EventBus.state_loaded.connect(_refresh)
	EventBus.offer_received.connect(func(_uid: String) -> void: _refresh())
	EventBus.repair_done.connect(_on_repair_done)
	EventBus.car_sold.connect(_on_car_sold)
	EventBus.staff_bought.connect(_on_staff_bought)
	EventBus.level_up.connect(_on_level_up)
	EventBus.inbox_changed.connect(_refresh)
	EventBus.costs_paid.connect(_on_costs_paid)
	EventBus.business_changed.connect(_on_business_changed)
	EventBus.quests_changed.connect(_refresh_guide)
	EventBus.money_changed.connect(func(_value: int) -> void: _refresh_guide())
	EventBus.app_resumed.connect(_welcome_back)
	Economy.refresh_quests()
	_was_won = GameState.data.won
	_refresh()
	_welcome_back.call_deferred()


func _open_garage() -> void:
	if Economy.has_garage():
		UIManager.open(GARAGE_SCENE)
	else:
		UIManager.open(SLOT_SCENE, func(popup: Control) -> void: popup.kind = "garage")


## Vừa đạt đích thì mở bảng tổng kết một lần.
func _on_business_changed() -> void:
	if GameState.data.won and not _was_won:
		_was_won = true
		AudioManager.play("level")
		UIManager.open(JOURNEY_SCENE)
		UIManager.burst(UIManager.screen_point(0.5, 0.4), Color(1.0, 0.82, 0.15), 90)
	_refresh()


func _borrow() -> void:
	if Economy.borrow():
		AudioManager.play("cash")
		UIManager.toast(tr("MSG_BORROWED") % [MoneyFormat.short(GameState.data.loan),
				roundi(float(Economy.balance["loan"]["repay_ratio"]) * 100)])


func _welcome_back() -> void:
	var report := Economy.collect_offline()
	if not report.is_empty():
		UIManager.open(OFFLINE_SCENE, func(popup: Control) -> void: popup.report = report)


func _add_hint() -> void:
	_hint_pill = PanelContainer.new()
	_hint_pill.theme_type_variation = &"HudPill"
	_hint_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(_hint_pill, Rect2(0.05, 0.803, 0.9, 0.045))
	add_child(_hint_pill)
	_hint = UIKit.label(_hint_pill, "", 32, true)
	_hint.theme_type_variation = &"HudLabel"
	_hint.add_theme_font_size_override("font_size", 32)
	_arrow = GuideArrow.new()
	add_child(_arrow)


func _refresh_guide() -> void:
	var data := GameState.data
	var action := GuideSystem.next_action(data, Economy.claimable_quests(),
			ProgressionSystem.garage_ready_money(Economy.balance), Economy.can_borrow(),
			Economy.poor_offers())
	_loan.visible = Economy.can_borrow()
	_loan.text = tr("MAIN_LOAN") % MoneyFormat.short(int(Economy.balance["loan"]["amount"]))
	var step := GuideSystem.tutorial_step(data)
	var key: String = GuideSystem.Action.keys()[action]
	_hint_pill.visible = action != GuideSystem.Action.NONE
	_hint.text = tr("HINT_" + key)
	if step > 0 and action != GuideSystem.Action.BORROW:
		_hint.text = "%d/%d · %s" % [step, GuideSystem.tutorial_total(data), _hint.text]
	_arrow.target = _buttons.get(ACTION_BUTTONS.get(action, ""))
	# Không có việc gấp thì nhắc người chơi lên đời.
	if action in [GuideSystem.Action.NONE, GuideSystem.Action.BUY] and step == 0 \
			and BusinessSystem.can_advance(data, Economy.balance):
		_hint_pill.visible = true
		_hint.text = tr("HINT_ADVANCE")
		_arrow.target = null
	var claimable := Economy.claimable_quests()
	_buttons["MAIN_QUESTS"].text = tr("MAIN_QUESTS") if claimable == 0 \
			else "%s (%d)" % [tr("MAIN_QUESTS"), claimable]


func _add_area(key: String, rect: Rect2) -> void:
	var block := AreaArt.create(key)
	_blocks[key] = block
	if key == "AREA_SHOWROOM":
		_showroom_art = block
	_place(block, rect)
	add_child(block)
	var label := Label.new()
	label.text = tr(key)
	label.theme_type_variation = &"HudLabel"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# Tên khu nằm trên biển nền tối để không chìm vào hoa văn.
	var plate := StyleBoxFlat.new()
	plate.bg_color = Color(0.1, 0.11, 0.14, 0.72)
	plate.set_corner_radius_all(16)
	plate.content_margin_left = 18
	plate.content_margin_right = 18
	label.add_theme_stylebox_override("normal", plate)
	# Bãi đỗ ghi tên ở mép dưới, các khu khác ở mép trên.
	var edge := 1.0 if key == "AREA_PARKING" else 0.0
	label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM if edge > 0.0 else Control.PRESET_CENTER_TOP)
	label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	label.offset_top = -52.0 if edge > 0.0 else 4.0
	label.visible = key != "AREA_ROAD"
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


## Vị trí các xe đang trưng bày, để khách đến xem.
func _showroom_cars(ambient: Control) -> Array:
	var cars: Array = []
	for slot in _showroom_grid.get_children():
		if slot is SalonSlot and slot.kind == SalonSlot.Kind.CAR and not slot.is_queued_for_deletion():
			cars.append({"center": slot.get_global_rect().get_center() - ambient.global_position,
					"offer": slot.has_offer})
	return cars


## Vị trí các xe đang sửa, để thợ tới làm.
func _repairing_cars(crew: Control) -> Array:
	var spots: Array = []
	for slot in _garage_grid.get_children():
		if slot.has_meta("repairing") and not slot.is_queued_for_deletion():
			spots.append(slot.get_global_rect().get_center() - crew.global_position)
	return spots


func _add_action_button(key: String, scene: PackedScene) -> void:
	var button := UIKit.button(_actions, tr(key), func() -> void: UIManager.open(scene), 0)
	button.add_theme_font_size_override("font_size", 28)
	_buttons[key] = button


func _refresh() -> void:
	var data := GameState.data
	_fill_grid(_garage_grid, CarInstance.State.IN_GARAGE, "garage", data.garage_slots,
			Vector2(130, 205))
	_fill_grid(_showroom_grid, CarInstance.State.IN_SHOWROOM, "showroom", data.showroom_slots,
			Vector2(190, 235))
	var has_garage := Economy.has_garage()
	_titles["AREA_GARAGE"].text = tr("AREA_GARAGE_CLOSED") if not has_garage else "%s %d/%d" % [
			tr("AREA_GARAGE"),
			MarketSystem.count_in_state(data, CarInstance.State.IN_GARAGE), data.garage_slots]
	var zone := ProgressionSystem.zone(data.level, Economy.balance)
	_showroom_art.tint = Color(zone["color"])
	_showroom_art.indoor = has_garage and zone["name"] != "ZONE_YARD"
	_titles["AREA_SHOWROOM"].text = "%s %d/%d" % [tr(zone["name"] if has_garage else "ZONE_STREET"),
			MarketSystem.count_in_state(data, CarInstance.State.IN_SHOWROOM), data.showroom_slots]
	var pending := AutomationSystem.pending_count(data)
	if not Economy.upgrade_proposal().is_empty():
		pending += 1
	# Chưa có quản lý thì giá khách trả đã thấy ở Sàn xe, khỏi thêm nút che bãi đỗ.
	_inbox.visible = data.manager and pending > 0
	_inbox.text = tr("MAIN_INBOX") % pending
	_refresh_guide()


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
		if not car.repair_part.is_empty():
			slot.add_child(Smoke.create(slot_size / 2.0))
			slot.set_meta("repairing", true)
		used += 1
	for i in range(used, slots):
		grid.add_child(SalonSlot.create(SalonSlot.Kind.EMPTY, slot_size))
	_add_locked_slot(grid, kind, slot_size)


## Ô che sương cho slot kế tiếp (hoặc cả gara chưa mở), chạm để xem giá mở.
func _add_locked_slot(grid: GridContainer, kind: String, slot_size: Vector2) -> void:
	var offer := Economy.slot_offer(kind)
	var closed := kind == "garage" and not Economy.has_garage()
	if offer["maxed"] and not closed:
		return
	var text := tr("SLOT_LOCKED") % MoneyFormat.short(offer["cost"])
	if closed:
		slot_size.x *= 2.0
		text = tr("GARAGE_OPEN_SLOT") % MoneyFormat.short(Economy.garage_open_cost())
	var slot := SalonSlot.create(SalonSlot.Kind.LOCKED, slot_size)
	var label := UIKit.label(slot, text, 28, true)
	label.theme_type_variation = &"HudLabel"
	label.add_theme_font_size_override("font_size", 28)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	slot.pressed.connect(func() -> void: UIManager.open(SLOT_SCENE,
			func(popup: Control) -> void: popup.kind = kind))
	grid.add_child(slot)


func _on_level_up(level: int) -> void:
	var waiting := _pending_level > 0
	_pending_level = level
	_refresh()
	if not waiting:
		# Hoãn tới cuối khung hình để biết lượt này có bán xe hay không.
		_open_level_popup.call_deferred()


func _open_level_popup() -> void:
	var wait := _sale_effect_until - Time.get_ticks_msec()
	if wait > 0:
		await get_tree().create_timer(wait / 1000.0).timeout
	var level := _pending_level
	_pending_level = 0
	AudioManager.play("level")
	# Lên nhiều cấp một lúc thì chỉ giữ bảng của cấp mới nhất.
	if is_instance_valid(_level_popup):
		UIManager.close(_level_popup)
	_level_popup = UIManager.open(LEVEL_SCENE, func(popup: Control) -> void: popup.level = level)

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
	_sale_effect_until = Time.get_ticks_msec() + SALE_EFFECT_MSEC
	AudioManager.play("cash")
	AudioManager.vibrate(60)
	UIManager.float_money(price)
	UIManager.burst(UIManager.screen_point(0.5, 0.55), Color(0.35, 0.85, 0.35), 60)
	UIManager.toast(tr("MSG_SOLD") % MoneyFormat.short(price))
	_drive_away()


func _on_staff_bought(uid: String) -> void:
	var car := RepairSystem.find_car(GameState.data, uid)
	if car != null:
		UIManager.toast(tr("MSG_STAFF_BOUGHT") % Economy.model_of(car).full_name())


func _on_costs_paid(amount: int) -> void:
	var debt := GameState.data.debt
	UIManager.toast(tr("MSG_COSTS") % MoneyFormat.short(amount) if debt <= 0
			else tr("MSG_IN_DEBT") % MoneyFormat.short(debt))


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
