class_name QuestSystem
## Nhiệm vụ ngày/tuần. Tiến độ = số liệu cộng dồn trừ mốc lúc nhận nhiệm vụ.

const SCOPES: Array[String] = ["daily", "weekly"]


## Đổi bộ nhiệm vụ khi sang ngày/tuần mới. Trả về true nếu có thay đổi.
static func refresh(data: SaveData, day: int, config: Dictionary,
		rng: RandomNumberGenerator) -> bool:
	var changed := false
	for scope: String in SCOPES:
		var period := day if scope == "daily" else week_of(day)
		var current: Dictionary = data.quests.get(scope, {})
		if int(current.get("period", -1)) == period:
			continue
		# Chưa có gara thì không giao nhiệm vụ sửa xe.
		var pool: Array = config[scope].filter(func(quest: Dictionary) -> bool:
			return quest["stat"] != "repairs" or ProgressionSystem.has_garage(data))
		var entries: Array = []
		for i in mini(int(config[scope + "_count"]), pool.size()):
			var quest: Dictionary = pool.pop_at(rng.randi_range(0, pool.size() - 1))
			entries.append({"id": quest["id"], "start": data.stat(quest["stat"]), "claimed": false})
		data.quests[scope] = {"period": period, "entries": entries}
		changed = true
	return changed


## Tuần bắt đầu từ thứ Hai (ngày 0 của Unix là thứ Năm).
static func week_of(day: int) -> int:
	return floori((day + 3) / 7.0)


static func definition(config: Dictionary, scope: String, id: String) -> Dictionary:
	for quest: Dictionary in config[scope]:
		if quest["id"] == id:
			return quest
	return {}


## [{"scope", "quest", "progress", "claimed"}] theo thứ tự hiển thị.
static func list(data: SaveData, config: Dictionary) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for scope: String in SCOPES:
		for entry: Dictionary in data.quests.get(scope, {}).get("entries", []):
			var quest := definition(config, scope, entry["id"])
			if quest.is_empty():
				continue
			var progress := clampi(data.stat(quest["stat"]) - int(entry["start"]),
					0, int(quest["target"]))
			result.append({"scope": scope, "quest": quest, "progress": progress,
					"claimed": bool(entry["claimed"])})
	return result


static func claimable_count(data: SaveData, config: Dictionary) -> int:
	return list(data, config).filter(func(item: Dictionary) -> bool:
		return not item["claimed"] and item["progress"] >= int(item["quest"]["target"])).size()


## Đánh dấu đã nhận và trả về phần thưởng, rỗng nếu chưa đủ điều kiện.
static func claim(data: SaveData, config: Dictionary, scope: String, id: String) -> Dictionary:
	for item in list(data, config):
		if item["scope"] != scope or item["quest"]["id"] != id:
			continue
		if item["claimed"] or item["progress"] < int(item["quest"]["target"]):
			return {}
		for entry: Dictionary in data.quests[scope]["entries"]:
			if entry["id"] == id:
				entry["claimed"] = true
		data.add_stat("claimed")
		return item["quest"]
	return {}
