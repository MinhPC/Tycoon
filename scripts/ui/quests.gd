extends GamePopup
## Nhiệm vụ ngày, tuần, thành tựu và bộ sưu tập.

var _list: VBoxContainer


func _ready() -> void:
	add_title(tr("QUESTS_TITLE"))
	content.custom_minimum_size = Vector2(980, 0)
	_list = UIKit.scroll_list(body, get_viewport_rect().size.y, 0.65)
	add_button(tr("COMMON_CLOSE"), UIManager.close_top)
	EventBus.quests_changed.connect(_rebuild, CONNECT_DEFERRED)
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
	UIKit.label(_list, tr("ACHIEVEMENTS"), 46, true)
	for item in AchievementSystem.list(GameState.data, Economy.achievement_config):
		_add_achievement(item)
	UIKit.label(_list, tr("COLLECTIONS"), 46, true)
	var brands := AchievementSystem.collections(GameState.data, Economy.models,
			Economy.achievement_config)
	for brand: String in brands:
		_add_collection(brand, brands[brand])


func _add_achievement(item: Dictionary) -> void:
	var reward: Dictionary = item["reward"]
	var target := int(reward["target"])
	var title := "%s (%d/%d)" % [tr("ACH_" + str(item["id"]).to_upper())
			% _amount(item["stat"], target), item["tier"], item["tiers"]]
	var info := "%s / %s · %s" % [_amount(item["stat"], item["progress"]),
			_amount(item["stat"], target), tr("QUEST_REWARD") % [
			MoneyFormat.short(int(reward["money"])), int(reward["gems"])]]
	_add_card(title, info, item["progress"], target, item["done"],
			func() -> void: _celebrate(Economy.claim_achievement(item["id"])))


func _add_collection(brand: String, item: Dictionary) -> void:
	var info := "%d / %d · %s" % [item["sold"], item["total"], tr("SHOP_FREE_GEMS") % item["gems"]]
	_add_card(tr("COLLECTION_BRAND") % brand, info, item["sold"], item["total"], item["claimed"],
			func() -> void: _celebrate(Economy.claim_collection(brand)))


func _add_card(title: String, info: String, progress: int, target: int, claimed: bool,
		on_claim: Callable) -> void:
	var column := UIKit.vbox(UIKit.card(_list))
	UIKit.label(column, title, 38)
	var bar := ProgressBar.new()
	bar.max_value = target
	bar.value = progress
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 30)
	column.add_child(bar)
	UIKit.label(column, info, 30)
	var button := UIKit.button(column, tr("QUEST_CLAIMED" if claimed else "QUEST_CLAIM"),
			on_claim, 90)
	button.disabled = claimed or progress < target
	if not button.disabled:
		UIKit.pulse(button)


func _add_quest(item: Dictionary) -> void:
	var quest: Dictionary = item["quest"]
	var target := int(quest["target"])
	var info := "%s / %s · %s" % [_amount(quest["stat"], item["progress"]),
			_amount(quest["stat"], target), tr("QUEST_REWARD") % [
			MoneyFormat.short(int(quest["money"])), int(quest["gems"])]]
	_add_card(describe(quest), info, item["progress"], target, item["claimed"],
			func() -> void: _celebrate(Economy.claim_quest(item["scope"], quest["id"])))


func describe(quest: Dictionary) -> String:
	return tr("QUEST_" + str(quest["stat"]).to_upper()) % _amount(quest["stat"],
			int(quest["target"]))


func _amount(stat: String, value: int) -> String:
	return MoneyFormat.short(value) if stat == "profit" else str(value)


func _celebrate(claimed: bool) -> void:
	if not claimed:
		return
	AudioManager.play("cash")
	AudioManager.vibrate()
	UIManager.burst(UIManager.screen_point(0.5, 0.5), Color(0.35, 0.75, 1.0), 40)
	UIManager.toast(tr("SHOP_RECEIVED"))
