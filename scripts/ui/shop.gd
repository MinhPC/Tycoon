extends GamePopup
## Cửa hàng bản cá nhân: nhận kim cương miễn phí. Tiền chỉ kiếm được từ kinh doanh.


var _gems: Button


func _ready() -> void:
	add_title(tr("SHOP_TITLE"))
	var gems := int(Economy.balance["free_reward"]["gems"])
	_gems = add_button(tr("SHOP_FREE_GEMS") % gems, _claim)
	add_button(tr("COMMON_CLOSE"), UIManager.close_top)
	var timer := Timer.new()
	timer.autostart = true
	timer.timeout.connect(_refresh)
	add_child(timer)
	_refresh()


## Hết thời gian chờ thì mới bấm được.
func _refresh() -> void:
	var wait := Economy.free_gems_wait()
	_gems.disabled = wait > 0
	_gems.text = tr("SHOP_WAIT") % MoneyFormat.duration(wait) if wait > 0 \
			else tr("SHOP_FREE_GEMS") % int(Economy.balance["free_reward"]["gems"])


func _claim() -> void:
	if not Economy.claim_free_gems():
		return
	AudioManager.vibrate()
	UIManager.toast(tr("SHOP_RECEIVED"))
	_refresh()
