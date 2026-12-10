extends GamePopup
## Nhiệm vụ ngày và tuần.

var _list: VBoxContainer


func _ready() -> void:
	add_title(tr("QUESTS_TITLE"))
	content.custom_minimum_size = Vector2(980, 0)
	_list = UIKit.scroll_list(body, get_viewport_rect().size.y, 0.65)
	add_button(tr("COMMON_CLOSE"), UIManager.close_top)
	EventBus.quests_changed.connect(_rebuild)
	Economy.refresh_quests()
	_rebuild()


func _rebuild() -> void:
	UIKit.clear(_list)
	var scope := ""
	for item in QuestSystem.list(GameState.data, Economy.quest_config):
		if item["scope"] != scope:
			scope = item["scope"]
			UIKit.label(_list, tr("QUESTS_" + scope.to_upper()), 46, true)
		_add_quest(item)


func _add_quest(item: Dictionary) -> void:
	var quest: Dictionary = item["quest"]
	var target := int(quest["target"])
	var column := UIKit.vbox(UIKit.card(_list))
	UIKit.label(column, describe(quest), 38)
	var bar := ProgressBar.new()
	bar.max_value = target
	bar.value = item["progress"]
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 30)
	column.add_child(bar)
	var progress := "%s / %s" % [_amount(quest["stat"], item["progress"]),
			_amount(quest["stat"], target)]
	UIKit.label(column, "%s · %s" % [progress, tr("QUEST_REWARD") % [
			MoneyFormat.short(int(quest["money"])), int(quest["gems"])]], 30)
	var button := UIKit.button(column, tr("QUEST_CLAIMED" if item["claimed"] else "QUEST_CLAIM"),
			_claim.bind(item["scope"], quest["id"]), 90)
	button.disabled = item["claimed"] or item["progress"] < target
	if not button.disabled:
		UIKit.pulse(button)


func describe(quest: Dictionary) -> String:
	return tr("QUEST_" + str(quest["stat"]).to_upper()) % _amount(quest["stat"],
			int(quest["target"]))


func _amount(stat: String, value: int) -> String:
	return MoneyFormat.short(value) if stat == "profit" else str(value)


func _claim(scope: String, id: String) -> void:
	if Economy.claim_quest(scope, id):
		AudioManager.play("cash")
		AudioManager.vibrate()
		UIManager.burst(UIManager.screen_point(0.5, 0.5), Color(0.35, 0.75, 1.0), 40)
		UIManager.toast(tr("SHOP_RECEIVED"))
