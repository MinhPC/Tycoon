extends GamePopup
## "Khi bạn vắng mặt": tiền đã cộng, có thể nhân đôi.

## {"seconds", "income", "repairs", "sales", "sales_income"}
var report: Dictionary = {}


func _ready() -> void:
	add_title(tr("OFFLINE_TITLE"))
	var seconds := int(report["seconds"])
	@warning_ignore("integer_division")
	var hours := seconds / 3600
	@warning_ignore("integer_division")
	var minutes := seconds % 3600 / 60
	UIKit.label(body, tr("OFFLINE_TIME") % [hours, minutes], 34, true)
	UIKit.label(body, "+" + MoneyFormat.short(report["income"]), 90, true) \
			.add_theme_color_override("font_color", Color(0.1, 0.55, 0.15))
	if report["repairs"] > 0:
		UIKit.label(body, tr("OFFLINE_REPAIRS") % report["repairs"], 36, true)
	if report["sales"] > 0:
		UIKit.label(body, tr("OFFLINE_SALES") % [report["sales"],
				MoneyFormat.short(report["sales_income"])], 36, true)
	add_button(tr("OFFLINE_DOUBLE"), _double)
	add_button(tr("COMMON_CLOSE"), UIManager.close_top)


func _double() -> void:
	UIManager.close_top()
	AdService.show_rewarded(func() -> void:
		Economy.add_money(report["income"])
		SaveManager.save_game()
		AudioManager.play("cash")
		UIManager.float_money(report["income"]))
