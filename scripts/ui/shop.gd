extends GamePopup
## Cửa hàng bản cá nhân: nhận thưởng miễn phí qua AdService.


func _ready() -> void:
	add_title(tr("SHOP_TITLE"))
	var money := int(Economy.balance["free_reward"]["money"])
	var gems := int(Economy.balance["free_reward"]["gems"])
	add_button(tr("SHOP_FREE_MONEY") % MoneyFormat.short(money),
			_claim.bind(Economy.claim_free_money))
	add_button(tr("SHOP_FREE_GEMS") % gems, _claim.bind(Economy.claim_free_gems))
	add_button(tr("COMMON_CLOSE"), UIManager.close_top)


func _claim(reward: Callable) -> void:
	AdService.show_rewarded(func() -> void:
		reward.call()
		AudioManager.vibrate()
		UIManager.toast(tr("SHOP_RECEIVED")))
