extends GamePopup
## Thuê và nâng cấp nhân viên.

var _list: VBoxContainer
## id đang chờ bấm lần nữa để cho nghỉ.
var _confirm := ""


func _ready() -> void:
	add_title(tr("STAFF_TITLE"))
	content.custom_minimum_size = Vector2(980, 0)
	_list = UIKit.scroll_list(body, get_viewport_rect().size.y, 0.62)
	add_button(tr("COMMON_CLOSE"), UIManager.close_top)
	_rebuild()


func _rebuild() -> void:
	UIKit.clear(_list)
	var data := GameState.data
	_add_costs()
	for entry: Dictionary in Economy.staff_config["staff"]:
		var id: String = entry["id"]
		var level := StaffSystem.level(data, id)
		var column := UIKit.vbox(UIKit.card(_list))
		UIKit.label(column, "%s · %s %d/%d" % [tr("STAFF_" + id.to_upper()), tr("STAFF_LEVEL"),
				level, int(entry["max"])], 42)
		var info := UIKit.label(column, tr("STAFF_INFO_" + id.to_upper())
				% roundi(float(entry["effect"]) * 100), 30)
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var salary := level if level > 0 else 1
		UIKit.label(column, tr("STAFF_SALARY") % MoneyFormat.short(int(entry["salary"]) * salary), 30)
		var text := tr("STAFF_MAXED")
		if level < int(entry["max"]):
			text = tr("STAFF_HIRE" if level == 0 else "STAFF_UPGRADE") % MoneyFormat.short(
					StaffSystem.hire_cost(data, Economy.staff_config, id))
		if data.level < int(entry["unlock_level"]):
			text = tr("STAFF_NEEDS_LEVEL") % int(entry["unlock_level"])
		if not Economy.has_garage():
			text = tr("STAFF_NEEDS_GARAGE")
		var button := UIKit.button(column, text, _hire.bind(id), 90)
		button.disabled = (not Economy.has_garage() or level >= int(entry["max"])
				or data.level < int(entry["unlock_level"]))
		if level > 0 and data.manager and id in AutomationSystem.WORKERS:
			_add_choices(column, id)
		if level > 0:
			UIKit.button(column, tr("STAFF_DISMISS_CONFIRM" if _confirm == id else "STAFF_DISMISS"),
					_dismiss.bind(id), 70)


## Tổng chi mỗi giờ và khoản đang nợ.
func _add_costs() -> void:
	var column := UIKit.vbox(UIKit.card(_list))
	UIKit.label(column, tr("COST_HOURLY") % [MoneyFormat.short(Economy.rent_per_hour()),
			MoneyFormat.short(Economy.salaries_per_hour())], 32)
	if GameState.data.loan > 0:
		UIKit.label(column, tr("COST_LOAN") % [MoneyFormat.short(GameState.data.loan),
				roundi(float(Economy.balance["loan"]["repay_ratio"]) * 100)], 32)
	if GameState.data.debt > 0:
		var warning := UIKit.label(column, tr("COST_DEBT") % MoneyFormat.short(GameState.data.debt), 32)
		warning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		warning.add_theme_color_override("font_color", Color(0.8, 0.1, 0.1))


func _dismiss(id: String) -> void:
	if _confirm == id:
		_confirm = ""
		Economy.dismiss_staff(id)
	else:
		_confirm = id
	_rebuild.call_deferred()


## Phần người chơi quyết: có để nhân viên tự làm không, môi giới được chi bao nhiêu.
func _add_choices(column: VBoxContainer, id: String) -> void:
	var on := AutomationSystem.chosen(GameState.data, id)
	UIKit.button(column, tr("STAFF_AUTO_" + id.to_upper())
			% tr("COMMON_ON" if on else "COMMON_OFF"), func() -> void:
		Economy.set_auto(id, not on)
		_rebuild.call_deferred(), 90)
	if id == "broker" and on:
		UIKit.button(column, tr("STAFF_BUDGET")
				% roundi(AutomationSystem.budget(GameState.data, Economy.balance) * 100),
				func() -> void:
			Economy.cycle_auto_budget()
			_rebuild.call_deferred(), 90)


func _hire(id: String) -> void:
	match Economy.hire_staff(id):
		StaffSystem.Result.OK:
			AudioManager.play("level")
			AudioManager.vibrate()
			_rebuild.call_deferred()
		StaffSystem.Result.NO_MONEY:
			UIManager.toast(tr("MSG_NO_MONEY"))
