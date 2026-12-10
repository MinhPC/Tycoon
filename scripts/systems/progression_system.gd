class_name ProgressionSystem
## Mở rộng salon: slot gara/trưng bày, khu vực và thứ mở khoá theo cấp.

enum Result { OK, MAXED, NO_LEVEL, NO_MONEY, NO_GEMS }


## {"maxed": bool, "cost": int, "gems": int, "level": int}. `kind`: "garage" | "showroom".
static func slot_offer(data: SaveData, kind: String, balance: Dictionary) -> Dictionary:
	var cfg: Dictionary = balance["slots"][kind]
	var owned := int(data.get(kind + "_slots"))
	var bought := maxi(0, owned - int(balance["start"][kind + "_slots"]))
	return {
		"maxed": owned >= int(cfg["max"]),
		"cost": roundi(float(cfg["base_cost"]) * pow(float(cfg["growth"]), bought)),
		"gems": int(cfg["gem_cost"]),
		"level": int(cfg["first_level"]) + bought * int(cfg["level_step"]),
	}


## Mua bằng tiền cần đủ cấp; kim cương cho mở sớm.
static func buy_slot(data: SaveData, kind: String, with_gems: bool,
		balance: Dictionary) -> Result:
	var offer := slot_offer(data, kind, balance)
	if offer["maxed"]:
		return Result.MAXED
	if with_gems:
		if data.gems < offer["gems"]:
			return Result.NO_GEMS
		data.gems -= offer["gems"]
	else:
		if data.level < offer["level"]:
			return Result.NO_LEVEL
		if data.money < offer["cost"]:
			return Result.NO_MONEY
		data.money -= offer["cost"]
	data.set(kind + "_slots", int(data.get(kind + "_slots")) + 1)
	return Result.OK


static func zone(level: int, balance: Dictionary) -> Dictionary:
	var current: Dictionary = balance["zones"][0]
	for entry: Dictionary in balance["zones"]:
		if level >= int(entry["level"]):
			current = entry
	return current


## Tên các mẫu xe mở khoá đúng ở cấp này.
static func models_unlocked_at(level: int, models: Dictionary) -> PackedStringArray:
	var names := PackedStringArray()
	for model: CarModel in models.values():
		if model.unlock_level == level:
			names.append(model.full_name())
	return names
