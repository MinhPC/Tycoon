extends GamePopup
## Việc chờ người chơi chốt: xe môi giới xin mua và giá khách đang trả.

var _list: VBoxContainer


func _ready() -> void:
	add_title(tr("INBOX_TITLE"))
	content.custom_minimum_size = Vector2(980, 0)
	_list = UIKit.scroll_list(body, get_viewport_rect().size.y, 0.62)
	add_button(tr("COMMON_CLOSE"), UIManager.close_top)
	EventBus.cars_changed.connect(_rebuild)
	EventBus.inbox_changed.connect(_rebuild)
	EventBus.business_changed.connect(_rebuild)
	_rebuild()


func _rebuild() -> void:
	UIKit.clear(_list)
	var data := GameState.data
	var proposal := Economy.upgrade_proposal()
	if not proposal.is_empty():
		_add_upgrade(proposal)
	if data.deal != null:
		_add_deal(data.deal)
	for car: CarInstance in data.cars:
		if car.state == CarInstance.State.IN_SHOWROOM and car.offer > 0:
			_add_offer(car)
	if _list.get_child_count() == 0:
		var label := UIKit.label(_list, tr("INBOX_EMPTY"), 36, true)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


## Khung chung: ảnh xe, tên, rồi các dòng chữ do nơi gọi thêm.
func _add_card(car: CarInstance) -> Array[VBoxContainer]:
	var model := Economy.model_of(car)
	var column := UIKit.vbox(UIKit.card(_list))
	var top := UIKit.hbox(column, 24)
	top.add_child(CarSprite.for_car(car, model.colors[car.color_index], Vector2(100, 200)))
	var info := UIKit.vbox(top, 8)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIKit.label(info, "%s · %d" % [model.full_name(), car.year], 42)
	return [column, info]


func _add_deal(car: CarInstance) -> void:
	var card := _add_card(car)
	var fixed := CarInstance.from_dict(car.to_dict())
	var repair := 0
	for part: String in Economy.balance["condition_weights"]:
		repair += Economy.repair_quote(car, part)["cost"] if float(car.get(part)) < 1.0 else 0
		fixed.set(part, 1.0)
	UIKit.label(card[1], tr("INBOX_DEAL"), 32) \
			.add_theme_color_override("font_color", Color(0.75, 0.35, 0.05))
	UIKit.label(card[1], tr("INBOX_DEAL_INFO") % [MoneyFormat.short(car.purchase_price),
			MoneyFormat.short(repair)], 36)
	UIKit.label(card[1], tr("INBOX_DEAL_PROFIT") % MoneyFormat.short(
			Economy.estimate_value(fixed) - car.purchase_price - repair), 36) \
			.add_theme_color_override("font_color", Color(0.1, 0.5, 0.15))
	var buttons := UIKit.hbox(card[0])
	UIKit.button(buttons, tr("INBOX_SKIP"), func() -> void: Economy.reject_deal())
	UIKit.button(buttons, tr("CAR_BUY"), _buy)


func _add_upgrade(proposal: Dictionary) -> void:
	var column := UIKit.vbox(UIKit.card(_list))
	var what := tr("STAFF_" + String(proposal["id"]).to_upper()) if proposal["type"] == "staff" \
			else tr("SLOT_TITLE_" + String(proposal["id"]).to_upper())
	UIKit.label(column, tr("INBOX_UPGRADE"), 32) \
			.add_theme_color_override("font_color", Color(0.75, 0.35, 0.05))
	UIKit.label(column, "%s · %s" % [what, MoneyFormat.short(proposal["cost"])], 40)
	var buttons := UIKit.hbox(column)
	UIKit.button(buttons, tr("INBOX_LATER"), func() -> void: Economy.snooze_upgrade())
	UIKit.button(buttons, tr("INBOX_APPROVE"), func() -> void: Economy.accept_upgrade())


func _add_offer(car: CarInstance) -> void:
	var card := _add_card(car)
	UIKit.label(card[1], tr("GARAGE_VALUE") % MoneyFormat.short(Economy.estimate_value(car)), 30)
	UIKit.label(card[1], tr("SHOWROOM_OFFER") % MoneyFormat.short(car.offer), 48) \
			.add_theme_color_override("font_color", Color(0.1, 0.5, 0.15))
	var profit := car.offer - car.capital()
	UIKit.label(card[1], tr("SHOWROOM_PROFIT") % MoneyFormat.short(profit), 32) \
			.add_theme_color_override("font_color",
			Color(0.1, 0.5, 0.15) if profit >= 0 else Color(0.8, 0.1, 0.1))
	var uid := car.uid
	var buttons := UIKit.hbox(card[0])
	UIKit.button(buttons, tr("CAR_REJECT"), func() -> void: Economy.reject_offer(uid))
	UIKit.button(buttons, tr("CAR_SELL"), func() -> void: _sell(uid))


func _buy() -> void:
	var result := Economy.accept_deal()
	if result == MarketSystem.Result.NO_SLOT:
		UIManager.toast(tr("MSG_NO_SLOT"))
	elif result == MarketSystem.Result.NO_MONEY:
		UIManager.toast(tr("MSG_NO_MONEY"))


## Bán được thì đóng bảng để xem người mua lái xe về.
func _sell(uid: String) -> void:
	if Economy.sell_to_customer(uid) == CustomerSystem.Result.OK:
		UIManager.close_all()
