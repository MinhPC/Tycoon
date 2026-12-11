extends GamePopup
## Chi tiết một chiếc xe đã mua: chỉ số, vốn, lịch sử sửa, niêm yết / bán.

var uid: String = ""

var _column: VBoxContainer
## Đã bấm bán nhanh một lần, chờ bấm lần nữa.
var _confirm_quick := false


func _ready() -> void:
	_column = UIKit.vbox(body, 16)
	add_button(tr("COMMON_CLOSE"), UIManager.close_top)
	EventBus.cars_changed.connect(_rebuild)
	EventBus.offer_received.connect(func(_uid: String) -> void: _rebuild())
	EventBus.inbox_changed.connect(_rebuild)
	_rebuild()


func _rebuild() -> void:
	var car := RepairSystem.find_car(GameState.data, uid)
	UIKit.clear(_column)
	if car == null:
		UIKit.label(_column, tr("CAR_GONE"), 40, true)
		return
	var model := Economy.model_of(car)
	UIKit.label(_column, "%s · %d" % [model.full_name(), car.year], 54, true)
	UIKit.label(_column, tr("CAR_KM") % MoneyFormat.grouped(car.km), 30, true)
	_add_sprite(car, model)

	var value := Economy.estimate_value(car)
	UIKit.label(_column, tr("GARAGE_COST") % [MoneyFormat.short(car.capital()),
			MoneyFormat.short(car.purchase_price), MoneyFormat.short(car.repair_spent)], 32, true)
	UIKit.label(_column, tr("GARAGE_VALUE") % MoneyFormat.short(value), 40, true)
	_add_history(car)

	if car.state == CarInstance.State.IN_GARAGE:
		var list_button := UIKit.button(_column, tr("CAR_LIST"), func() -> void: _list_car())
		list_button.disabled = not car.repair_part.is_empty()
	else:
		var offer_text := tr("SHOWROOM_NO_OFFER") if car.offer <= 0 \
				else tr("SHOWROOM_OFFER") % MoneyFormat.short(car.offer)
		UIKit.label(_column, offer_text, 44, true)
		if car.offer > 0:
			_add_profit(car.offer - car.capital())
		var row := UIKit.hbox(_column)
		var reject := UIKit.button(row, tr("CAR_REJECT"),
				func() -> void: Economy.reject_offer(uid))
		var sell := UIKit.button(row, tr("CAR_SELL"), func() -> void: _sell(false))
		reject.disabled = car.offer <= 0
		sell.disabled = car.offer <= 0
		if Economy.has_garage():
			UIKit.button(_column, tr("CAR_UNLIST"), func() -> void: _unlist())
	var price := Economy.quick_sell_price(car)
	var quick := UIKit.button(_column,
			tr("CAR_QUICK_CONFIRM" if _confirm_quick else "CAR_QUICK_SELL") % MoneyFormat.short(price),
			func() -> void: _quick_sell())
	if _confirm_quick:
		_add_profit(price - car.capital())
	quick.disabled = not car.repair_part.is_empty()


func _add_profit(profit: int) -> void:
	var text := tr("SHOWROOM_PROFIT") % MoneyFormat.short(profit) if profit >= 0 \
			else tr("CAR_LOSS") % MoneyFormat.short(-profit)
	UIKit.label(_column, text, 36, true).add_theme_color_override("font_color",
			Color(0.1, 0.5, 0.15) if profit >= 0 else Color(0.8, 0.1, 0.1))


## Bán nhanh luôn rẻ hơn khách lẻ nhiều nên phải bấm hai lần.
func _quick_sell() -> void:
	if _confirm_quick:
		_sell(true)
		return
	_confirm_quick = true
	_rebuild.call_deferred()


## Xe "thở" nhẹ cho sinh động.
func _add_sprite(car: CarInstance, model: CarModel) -> void:
	var holder := CenterContainer.new()
	holder.custom_minimum_size = Vector2(0, 380)
	_column.add_child(holder)
	var sprite := CarSprite.for_car(car, model.colors[car.color_index], Vector2(180, 360))
	sprite.pivot_offset = Vector2(90, 180)
	holder.add_child(sprite)
	var tween := sprite.create_tween().set_loops()
	tween.tween_property(sprite, "scale", Vector2(1.04, 1.04), 0.9).set_trans(Tween.TRANS_SINE)
	tween.tween_property(sprite, "scale", Vector2.ONE, 0.9).set_trans(Tween.TRANS_SINE)


func _add_history(car: CarInstance) -> void:
	var lines := PackedStringArray()
	for part: String in Economy.balance["condition_weights"]:
		var now := roundi(float(car.get(part)) * 100)
		var before := roundi(float(car.bought_parts.get(part, car.get(part))) * 100)
		var name_text := tr("PART_" + part.to_upper())
		lines.append("%s %d%%" % [name_text, now] if before == now
				else "%s %d%% → %d%%" % [name_text, before, now])
	UIKit.label(_column, "\n".join(lines), 30, true)


func _list_car() -> void:
	var result := Economy.list_car(uid)
	if result == CustomerSystem.Result.NO_SLOT:
		UIManager.toast(tr("MSG_NO_SHOWROOM_SLOT"))
	elif result == CustomerSystem.Result.OK:
		UIManager.toast(tr("MSG_LISTED"))
		UIManager.close_top()


func _unlist() -> void:
	if Economy.unlist_car(uid) == CustomerSystem.Result.NO_SLOT:
		UIManager.toast(tr("MSG_NO_SLOT"))


func _sell(quick: bool) -> void:
	# Đóng trước khi bán để popup không dựng lại một chiếc xe không còn,
	# và để thấy người mua lái xe ra khỏi salon.
	UIManager.close_all()
	if quick:
		Economy.quick_sell(uid)
	else:
		Economy.sell_to_customer(uid)
