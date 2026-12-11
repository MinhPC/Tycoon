extends GamePopup
## Gara: danh sách xe đang nằm trong gara.

const CARD_SCENE := preload("res://scenes/components/garage_card.tscn")
const DETAIL_SCENE := preload("res://scenes/car_detail.tscn")

## Thời gian chiếu cảnh "đã xong" (giây).
const CELEBRATE_SECONDS := 2.5

var _list: VBoxContainer
## uid -> hạng mục vừa sửa xong.
var _just_done := {}


func _ready() -> void:
	add_title(tr("GARAGE_TITLE"))
	content.custom_minimum_size = Vector2(980, 0)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, get_viewport_rect().size.y * 0.66)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 20)
	scroll.add_child(_list)

	add_button(tr("COMMON_CLOSE"), UIManager.close_top)

	var timer := Timer.new()
	timer.wait_time = 0.2
	timer.autostart = true
	timer.timeout.connect(_tick)
	add_child(timer)

	EventBus.repair_done.connect(_on_repair_done)
	EventBus.cars_changed.connect(_rebuild)
	Economy.finish_due_repairs()
	_rebuild()


func _tick() -> void:
	for card in _list.get_children():
		if card.has_method("tick"):
			card.tick()


func _rebuild() -> void:
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	for car: CarInstance in GameState.data.cars:
		# Xe vừa sửa xong đã tự lên sàn vẫn giữ thẻ lại cho hết cảnh "đã xong".
		if car.state != CarInstance.State.IN_GARAGE and not _just_done.has(car.uid):
			continue
		var card := CARD_SCENE.instantiate()
		card.setup(car, _just_done.get(car.uid, ""))
		card.repair_requested.connect(_on_repair)
		card.repair_all_requested.connect(_on_repair_all)
		card.rush_requested.connect(_on_rush)
		card.list_requested.connect(_on_list)
		card.detail_requested.connect(_on_detail)
		card.wash_finished.connect(_on_washed)
		_list.add_child(card)
	if _list.get_child_count() == 0:
		var label := Label.new()
		label.text = tr("GARAGE_EMPTY")
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_list.add_child(label)


func _on_repair_all(uid: String) -> void:
	_just_done.erase(uid)
	Economy.mark_washed(uid)
	var result := Economy.start_repair_all(uid, true)
	if result == RepairSystem.Result.NO_MONEY:
		UIManager.toast(tr("MSG_NO_MONEY"))
	elif result == RepairSystem.Result.OK:
		_show_card.call_deferred(uid)


func _on_repair(uid: String, part: String) -> void:
	_just_done.erase(uid)
	# Bắt đầu sửa giữa lúc đang rửa thì coi như đã rửa xong.
	Economy.mark_washed(uid)
	var result := Economy.start_repair(uid, part)
	if result == RepairSystem.Result.NO_MONEY:
		UIManager.toast(tr("MSG_NO_MONEY"))
	elif result == RepairSystem.Result.OK:
		_show_card.call_deferred(uid)


## Cuộn để khoang sửa của xe nằm trong tầm nhìn.
func _show_card(uid: String) -> void:
	await get_tree().process_frame
	for card in _list.get_children():
		if card.has_method("tick") and card.car.uid == uid:
			var scroll: ScrollContainer = _list.get_parent()
			scroll.scroll_vertical = int(card.position.y)


func _on_washed(uid: String) -> void:
	Economy.mark_washed(uid)
	AudioManager.play("repair")
	_on_repair_done(uid, RepairBay.WASH)
	_rebuild()


## Được phát ngay trước cars_changed nên lần dựng lại kế tiếp sẽ có cảnh ăn mừng.
func _on_repair_done(uid: String, part: String) -> void:
	_just_done[uid] = part
	await get_tree().create_timer(CELEBRATE_SECONDS).timeout
	if _just_done.get(uid, "") == part:
		_just_done.erase(uid)
		_rebuild()


func _on_rush(uid: String) -> void:
	if Economy.speed_up_repair(uid) == RepairSystem.Result.NO_GEMS:
		UIManager.toast(tr("MSG_NO_GEMS"))


func _on_list(uid: String) -> void:
	var result := Economy.list_car(uid)
	if result == CustomerSystem.Result.NO_SLOT:
		UIManager.toast(tr("MSG_NO_SHOWROOM_SLOT"))
	elif result == CustomerSystem.Result.OK:
		UIManager.toast(tr("MSG_LISTED"))


func _on_detail(uid: String) -> void:
	UIManager.open(DETAIL_SCENE, func(popup: Control) -> void: popup.uid = uid)
