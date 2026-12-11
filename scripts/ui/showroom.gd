extends GamePopup
## Sàn trưng bày: xe đang bán, giá khách trả, đếm ngược khách kế tiếp.

const DETAIL_SCENE := preload("res://scenes/car_detail.tscn")

var _list: VBoxContainer
## uid -> Label đếm ngược.
var _timers: Dictionary = {}


func _ready() -> void:
	add_title(tr("SHOWROOM_TITLE"))
	content.custom_minimum_size = Vector2(980, 0)
	UIKit.label(body, tr("SHOWROOM_REPUTATION") % GameState.data.stat("sold"), 32, true)
	_list = UIKit.scroll_list(body, get_viewport_rect().size.y, 0.62)
	add_button(tr("COMMON_CLOSE"), UIManager.close_top)

	var timer := Timer.new()
	timer.wait_time = 0.5
	timer.autostart = true
	timer.timeout.connect(_tick)
	add_child(timer)

	EventBus.cars_changed.connect(_rebuild)
	EventBus.offer_received.connect(func(_uid: String) -> void: _rebuild())
	EventBus.inbox_changed.connect(_rebuild)
	_rebuild()


func _tick() -> void:
	for car: CarInstance in GameState.data.cars:
		if _timers.has(car.uid):
			var left := maxi(0, car.next_offer_unix - Economy.now_unix())
			_timers[car.uid].text = tr("SHOWROOM_NEXT") % MoneyFormat.duration(left)


func _rebuild() -> void:
	UIKit.clear(_list)
	_timers.clear()
	for car: CarInstance in GameState.data.cars:
		if car.state == CarInstance.State.IN_SHOWROOM:
			_add_card(car)
	if _list.get_child_count() == 0:
		var label := UIKit.label(_list,
				tr("SHOWROOM_EMPTY" if Economy.has_garage() else "SHOWROOM_EMPTY_STREET"), 36, true)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tick()


func _add_card(car: CarInstance) -> void:
	var model := Economy.model_of(car)
	var column := UIKit.vbox(UIKit.card(_list))
	var top := UIKit.hbox(column, 24)
	top.add_child(CarSprite.for_car(car, model.colors[car.color_index], Vector2(100, 200)))
	var info := UIKit.vbox(top, 8)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIKit.label(info, "%s · %d" % [model.full_name(), car.year], 42)
	UIKit.label(info, tr("GARAGE_VALUE") % MoneyFormat.short(Economy.estimate_value(car)), 30)
	if car.offer > 0:
		UIKit.label(info, tr("SHOWROOM_OFFER") % MoneyFormat.short(car.offer), 48) \
				.add_theme_color_override("font_color", Color(0.1, 0.5, 0.15))
		var profit := car.offer - car.capital()
		UIKit.label(info, tr("SHOWROOM_PROFIT") % MoneyFormat.short(profit), 32) \
				.add_theme_color_override("font_color",
				Color(0.1, 0.5, 0.15) if profit >= 0 else Color(0.8, 0.1, 0.1))
	else:
		UIKit.label(info, tr("SHOWROOM_NO_OFFER"), 36)
	_timers[car.uid] = UIKit.label(info, "", 28)

	var buttons := UIKit.hbox(column)
	UIKit.button(buttons, tr("CAR_DETAIL"), func() -> void: UIManager.open(DETAIL_SCENE,
			func(popup: Control) -> void: popup.uid = car.uid))
	var reject: Button = null
	if car.offer > 0:
		reject = UIKit.button(buttons, tr("CAR_REJECT"),
				func() -> void: Economy.reject_offer(car.uid))
	var sell := UIKit.button(buttons, tr("CAR_SELL"),
			func() -> void: _sell(car.uid))
	sell.disabled = car.offer <= 0
	if reject != null and CustomerSystem.is_poor_offer(car, Economy.estimate_value(car),
			Economy.balance):
		UIKit.pulse(reject)
	elif car.offer > 0 and GuideSystem.tutorial_step(GameState.data) > 0:
		UIKit.pulse(sell)


## Bán được thì đóng bảng để xem người mua lái xe về.
func _sell(uid: String) -> void:
	if Economy.sell_to_customer(uid) == CustomerSystem.Result.OK:
		UIManager.close_all()
