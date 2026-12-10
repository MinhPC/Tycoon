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


## Việc đã xong chờ nhận thưởng lên đầu trang; việc đã nhận xuống cuối nhóm của nó.
func _rebuild() -> void:
	UIKit.clear(_list)
	var cards := _quest_cards() + _achievement_cards() + _collection_cards()
	var ready_cards := cards.filter(_is_ready)
	if not ready_cards.is_empty():
		UIKit.label(_list, tr("QUESTS_READY") % ready_cards.size(), 46, true)
		for card: Dictionary in ready_cards:
			_add_card(card)
	var sections := {}
	for card: Dictionary in cards:
		if _is_ready(card):
			continue
		if not sections.has(card["section"]):
			sections[card["section"]] = []
		sections[card["section"]].append(card)
	for section: String in sections:
		UIKit.label(_list, tr(section), 46, true)
		for claimed: bool in [false, true]:
			for card: Dictionary in sections[section]:
				if card["claimed"] == claimed:
					_add_card(card)


func _is_ready(card: Dictionary) -> bool:
	return not card["claimed"] and card["progress"] >= card["target"]


## Thẻ: {"section", "title", "info", "progress", "target", "claimed", "claim"}.
func _card(section: String, title: String, info: String, progress: int, target: int,
		claimed: bool, claim: Callable) -> Dictionary:
	return {"section": section, "title": title, "info": info, "progress": progress,
			"target": target, "claimed": claimed, "claim": claim}


func _quest_cards() -> Array:
	var cards: Array = []
	for item in QuestSystem.list(GameState.data, Economy.quest_config):
		var quest: Dictionary = item["quest"]
		var target := int(quest["target"])
		var info := "%s / %s · %s" % [_amount(quest["stat"], item["progress"]),
				_amount(quest["stat"], target), tr("QUEST_REWARD") % [
				MoneyFormat.short(int(quest["money"])), int(quest["gems"])]]
		var scope: String = item["scope"]
		var id: String = quest["id"]
		cards.append(_card("QUESTS_" + scope.to_upper(), describe(quest), info, item["progress"],
				target, item["claimed"],
				func() -> void: _celebrate(Economy.claim_quest(scope, id))))
	return cards


func _achievement_cards() -> Array:
	var cards: Array = []
	for item in AchievementSystem.list(GameState.data, Economy.achievement_config):
		var reward: Dictionary = item["reward"]
		var target := int(reward["target"])
		var title := "%s (%d/%d)" % [tr("ACH_" + str(item["id"]).to_upper())
				% _amount(item["stat"], target), item["tier"], item["tiers"]]
		var info := "%s / %s · %s" % [_amount(item["stat"], item["progress"]),
				_amount(item["stat"], target), tr("QUEST_REWARD") % [
				MoneyFormat.short(int(reward["money"])), int(reward["gems"])]]
		var id: String = item["id"]
		cards.append(_card("ACHIEVEMENTS", title, info, item["progress"], target, item["done"],
				func() -> void: _celebrate(Economy.claim_achievement(id))))
	return cards


func _collection_cards() -> Array:
	var cards: Array = []
	var brands := AchievementSystem.collections(GameState.data, Economy.models,
			Economy.achievement_config)
	for brand: String in brands:
		var item: Dictionary = brands[brand]
		var info := "%d / %d · %s" % [item["sold"], item["total"],
				tr("SHOP_FREE_GEMS") % item["gems"]]
		cards.append(_card("COLLECTIONS", tr("COLLECTION_BRAND") % brand, info, item["sold"],
				item["total"], item["claimed"],
				func() -> void: _celebrate(Economy.claim_collection(brand))))
	return cards


func _add_card(card: Dictionary) -> void:
	var column := UIKit.vbox(UIKit.card(_list))
	UIKit.label(column, card["title"], 38)
	var bar := ProgressBar.new()
	bar.max_value = card["target"]
	bar.value = card["progress"]
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 30)
	column.add_child(bar)
	UIKit.label(column, card["info"], 30)
	var claimed: bool = card["claimed"]
	var button := UIKit.button(column, tr("QUEST_CLAIMED" if claimed else "QUEST_CLAIM"),
			card["claim"], 90)
	button.disabled = not _is_ready(card)
	if not button.disabled:
		UIKit.pulse(button)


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
