class_name AchievementSystem
## Thành tựu nhiều bậc và bộ sưu tập theo hãng.


static func value_of(data: SaveData, stat: String) -> int:
	return data.level if stat == "level" else data.stat(stat)


## Mỗi thành tựu hiện bậc đang làm: {"id", "stat", "tier", "tiers", "progress", "reward", "done"}.
static func list(data: SaveData, config: Dictionary) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for entry: Dictionary in config["achievements"]:
		var tiers: Array = entry["tiers"]
		var claimed := int(data.achievements.get(entry["id"], 0))
		var tier := mini(claimed, tiers.size() - 1)
		var reward: Dictionary = tiers[tier]
		result.append({"id": entry["id"], "stat": entry["stat"], "tier": tier + 1,
				"tiers": tiers.size(), "reward": reward, "done": claimed >= tiers.size(),
				"progress": clampi(value_of(data, entry["stat"]), 0, int(reward["target"]))})
	return result


## {hãng: {"sold": int, "total": int, "gems": int, "claimed": bool}}
static func collections(data: SaveData, models: Dictionary, config: Dictionary) -> Dictionary:
	var result := {}
	for model: CarModel in models.values():
		if not result.has(model.brand):
			result[model.brand] = {"sold": 0, "total": 0, "gems": 0,
					"claimed": data.achievements.has("brand_" + model.brand)}
		var item: Dictionary = result[model.brand]
		item["total"] += 1
		item["gems"] += int(config["gems_per_brand_model"])
		if data.sold_models.has(model.id):
			item["sold"] += 1
	return result


static func claimable_count(data: SaveData, models: Dictionary, config: Dictionary) -> int:
	var count := 0
	for item in list(data, config):
		if not item["done"] and item["progress"] >= int(item["reward"]["target"]):
			count += 1
	for item: Dictionary in collections(data, models, config).values():
		if not item["claimed"] and item["sold"] >= item["total"]:
			count += 1
	return count


## Nhận bậc hiện tại, trả về phần thưởng hoặc rỗng.
static func claim(data: SaveData, config: Dictionary, id: String) -> Dictionary:
	for item in list(data, config):
		if item["id"] != id:
			continue
		if item["done"] or item["progress"] < int(item["reward"]["target"]):
			return {}
		data.achievements[id] = int(data.achievements.get(id, 0)) + 1
		data.add_stat("claimed")
		return item["reward"]
	return {}


static func claim_collection(data: SaveData, models: Dictionary, config: Dictionary,
		brand: String) -> Dictionary:
	var item: Dictionary = collections(data, models, config).get(brand, {})
	if item.is_empty() or item["claimed"] or item["sold"] < item["total"]:
		return {}
	data.achievements["brand_" + brand] = 1
	data.add_stat("claimed")
	return {"money": 0, "gems": item["gems"]}
