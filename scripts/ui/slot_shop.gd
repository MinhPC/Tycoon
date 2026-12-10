extends GamePopup
## Mở thêm một slot gara hoặc trưng bày.

## "garage" | "showroom"
var kind := "garage"


func _ready() -> void:
	var offer := Economy.slot_offer(kind)
	add_title(tr("SLOT_TITLE_" + kind.to_upper()))
	var by_money := add_button(tr("SLOT_BUY_MONEY") % MoneyFormat.short(offer["cost"]),
			_buy.bind(false))
	if GameState.data.level < offer["level"]:
		by_money.disabled = true
		UIKit.label(body, tr("SLOT_NEEDS_LEVEL") % offer["level"], 32, true)
	add_button(tr("SLOT_BUY_GEMS") % offer["gems"], _buy.bind(true))
	add_button(tr("COMMON_CLOSE"), UIManager.close_top)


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
