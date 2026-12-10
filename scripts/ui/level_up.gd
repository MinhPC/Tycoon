extends GamePopup
## Chúc mừng lên cấp và liệt kê thứ vừa mở khoá.

var level := 1


func _ready() -> void:
	add_title(tr("LEVEL_TITLE") % level)
	var star := HudIcon.create(HudIcon.Kind.STAR, 200.0)
	star.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	body.add_child(star)
	var lines := PackedStringArray()
	lines.append(tr("LEVEL_GEMS") % int(Economy.balance["level"]["gems_per_level"]))
	var cars := ProgressionSystem.models_unlocked_at(level, Economy.models)
	if not cars.is_empty():
		lines.append(tr("LEVEL_NEW_CARS") % ", ".join(cars))
	for zone: Dictionary in Economy.balance["zones"]:
		if int(zone["level"]) == level:
			lines.append(tr("LEVEL_NEW_ZONE") % tr(zone["name"]))
	var label := UIKit.label(body, "\n".join(lines), 38, true)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_button(tr("COMMON_OK"), UIManager.close_top)
	UIManager.burst.call_deferred(UIManager.screen_point(0.5, 0.4), Color(1.0, 0.82, 0.15), 70)
