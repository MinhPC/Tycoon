extends GamePopup
## Mở thêm một slot gara hoặc trưng bày.

## "garage" | "showroom"
var kind := "garage"


func _ready() -> void:
	if kind == "garage" and not Economy.has_garage():
		_add_opening()
		return
	var offer := Economy.slot_offer(kind)
	add_title(tr("SLOT_TITLE_" + kind.to_upper()))
	var by_money := add_button(tr("SLOT_BUY_MONEY") % MoneyFormat.short(offer["cost"]),
			_buy.bind(false))
	if GameState.data.level < offer["level"]:
		by_money.disabled = true
		UIKit.label(body, tr("SLOT_NEEDS_LEVEL") % offer["level"], 32, true)
	add_button(tr("SLOT_BUY_GEMS") % offer["gems"], _buy.bind(true))
	add_button(tr("COMMON_CLOSE"), UIManager.close_top)


## Mở gara lần đầu: chỉ trả bằng tiền kiếm được từ mua bán.
func _add_opening() -> void:
	add_title(tr("GARAGE_OPEN_TITLE"))
	var info := UIKit.label(body, tr("GARAGE_OPEN_INFO")
			% int(Economy.balance["garage"]["open_slots"]), 32, true)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if ProgressionSystem.garage_leaves_broke(GameState.data, Economy.balance):
		var left := GameState.data.money - Economy.garage_open_cost()
		var warning := UIKit.label(body, tr("GARAGE_OPEN_WARNING") % MoneyFormat.short(left), 32, true)
		warning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		warning.add_theme_color_override("font_color", Color(0.8, 0.1, 0.1))
	add_button(tr("SLOT_BUY_MONEY") % MoneyFormat.short(Economy.garage_open_cost()), _open)
	add_button(tr("COMMON_CLOSE"), UIManager.close_top)


func _open() -> void:
	match Economy.open_garage():
		ProgressionSystem.Result.OK:
			AudioManager.play("level")
			AudioManager.vibrate()
			UIManager.close_top()
			UIManager.toast(tr("GARAGE_OPENED"))
		ProgressionSystem.Result.NO_MONEY:
			UIManager.toast(tr("MSG_NO_MONEY"))


func _buy(with_gems: bool) -> void:
	match Economy.buy_slot(kind, with_gems):
		ProgressionSystem.Result.OK:
			AudioManager.play("level")
			AudioManager.vibrate()
			UIManager.close_top()
			UIManager.toast(tr("SLOT_OPENED"))
		ProgressionSystem.Result.NO_MONEY:
			UIManager.toast(tr("MSG_NO_MONEY"))
		ProgressionSystem.Result.NO_GEMS:
			UIManager.toast(tr("MSG_NO_GEMS"))
