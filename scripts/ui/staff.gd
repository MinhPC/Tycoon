extends GamePopup
## Thuê và nâng cấp nhân viên.

var _list: VBoxContainer


func _ready() -> void:
	add_title(tr("STAFF_TITLE"))
	content.custom_minimum_size = Vector2(980, 0)
	_list = UIKit.scroll_list(body, get_viewport_rect().size.y, 0.62)
	add_button(tr("COMMON_CLOSE"), UIManager.close_top)
	_rebuild()


func _rebuild() -> void:
	UIKit.clear(_list)
	var data := GameState.data
	for entry: Dictionary in Economy.staff_config["staff"]:
		var id: String = entry["id"]
		var level := StaffSystem.level(data, id)
		var column := UIKit.vbox(UIKit.card(_list))
		UIKit.label(column, "%s · %s %d/%d" % [tr("STAFF_" + id.to_upper()), tr("STAFF_LEVEL"),
				level, int(entry["max"])], 42)
		var info := UIKit.label(column, tr("STAFF_INFO_" + id.to_upper())
				% roundi(float(entry["effect"]) * 100), 30)
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var text := tr("STAFF_MAXED")
		if level < int(entry["max"]):
			text = tr("STAFF_HIRE" if level == 0 else "STAFF_UPGRADE") % MoneyFormat.short(
					StaffSystem.hire_cost(data, Economy.staff_config, id))
		if data.level < int(entry["unlock_level"]):
			text = tr("STAFF_NEEDS_LEVEL") % int(entry["unlock_level"])
		var button := UIKit.button(column, text, _hire.bind(id), 90)
		button.disabled = level >= int(entry["max"]) or data.level < int(entry["unlock_level"])


func _hire(id: String) -> void:
	match Economy.hire_staff(id):
		StaffSystem.Result.OK:
			AudioManager.play("level")
			AudioManager.vibrate()
			_rebuild.call_deferred()
		StaffSystem.Result.NO_MONEY:
			UIManager.toast(tr("MSG_NO_MONEY"))
