extends GamePopup
## "Khi bạn vắng mặt": tổng kết phần đã cộng.

## {"seconds", "business", "net", "repairs", "sales", "sales_income", "bought", "spent", "pending", "costs", "debt"}
var report: Dictionary = {}


func _ready() -> void:
	add_title(tr("OFFLINE_TITLE"))
	var seconds := int(report["seconds"])
	@warning_ignore("integer_division")
	var hours := seconds / 3600
	@warning_ignore("integer_division")
	var minutes := seconds % 3600 / 60
	UIKit.label(body, tr("OFFLINE_TIME") % [hours, minutes], 34, true)
	# Số to là tiền thực thêm (hoặc bớt) sau khi trừ mua, sửa, chi phí và trả nợ.
	var net: int = report["net"]
	if net != 0:
		UIKit.label(body, ("+" if net > 0 else "") + MoneyFormat.short(net), 90, true) \
				.add_theme_color_override("font_color",
				Color(0.1, 0.55, 0.15) if net > 0 else Color(0.8, 0.1, 0.1))
		UIKit.label(body, tr("OFFLINE_NET"), 30, true)
	if report["business"] > 0:
		UIKit.label(body, tr("OFFLINE_BUSINESS") % MoneyFormat.short(report["business"]), 36, true)
	if report["bought"] > 0:
		UIKit.label(body, tr("OFFLINE_BOUGHT") % report["bought"], 36, true)
	if report["repairs"] > 0:
		UIKit.label(body, tr("OFFLINE_REPAIRS") % report["repairs"], 36, true)
	if report["sales"] > 0:
		UIKit.label(body, tr("OFFLINE_SALES") % [report["sales"],
				MoneyFormat.short(report["sales_income"])], 36, true)
	if report["spent"] > 0:
		UIKit.label(body, tr("OFFLINE_SPENT") % MoneyFormat.short(report["spent"]), 36, true)
	if report["costs"] > 0:
		UIKit.label(body, tr("OFFLINE_COSTS") % MoneyFormat.short(report["costs"]), 36, true)
	if report["debt"] > 0:
		var warning := UIKit.label(body, tr("COST_DEBT") % MoneyFormat.short(report["debt"]), 36, true)
		warning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		warning.add_theme_color_override("font_color", Color(0.8, 0.1, 0.1))
	if report["pending"] > 0:
		UIKit.label(body, tr("OFFLINE_WAITING") % report["pending"], 36, true) \
				.add_theme_color_override("font_color", Color(0.75, 0.35, 0.05))
		add_button(tr("OFFLINE_DECIDE"), _decide)
	add_button(tr("COMMON_CLOSE"), UIManager.close_top)


func _decide() -> void:
	UIManager.close_top()
	UIManager.open(load("res://scenes/inbox.tscn"))
