class_name ProgressionSystem
## Mở rộng salon: slot gara/trưng bày, khu vực và thứ mở khoá theo cấp.

enum Result { OK, MAXED, NO_LEVEL, NO_MONEY, NO_GEMS, NO_GARAGE }


## Chưa có gara là chặng mua bán trực tiếp: mua xong rao bán luôn, chưa sửa, chưa thuê người.
static func has_garage(data: SaveData) -> bool:
	return data.garage_slots > 0


## Số tiền nên có để mở gara mà vẫn còn vốn mua xe.
static func garage_ready_money(balance: Dictionary) -> int:
	return int(balance["garage"]["open_cost"]) + int(balance["garage"]["reserve"])


## Mở lúc này thì hết sạch cả vốn lẫn xe để bán.
static func garage_leaves_broke(data: SaveData, balance: Dictionary) -> bool:
	var cost := int(balance["garage"]["open_cost"])
	return (data.cars.is_empty() and data.money >= cost
			and data.money < garage_ready_money(balance))


static func open_garage(data: SaveData, balance: Dictionary) -> Result:
	if has_garage(data):
		return Result.MAXED
	var cost := int(balance["garage"]["open_cost"])
	if data.money < cost:
		return Result.NO_MONEY
	data.money -= cost
	data.garage_slots = int(balance["garage"]["open_slots"])
	return Result.OK


## {"maxed": bool, "cost": int, "gems": int, "level": int}. `kind`: "garage" | "showroom".
static func slot_offer(data: SaveData, kind: String, balance: Dictionary) -> Dictionary:
	var cfg: Dictionary = balance["slots"][kind]
	var owned := int(data.get(kind + "_slots"))
	var free := int(balance["garage"]["open_slots"] if kind == "garage"
			else balance["start"]["showroom_slots"])
	var bought := maxi(0, owned - free)
	return {
		"maxed": owned >= int(cfg["max"]),
		"cost": roundi(float(cfg["base_cost"]) * pow(float(cfg["growth"]), bought)),
		"gems": int(cfg["gem_cost"]),
		"level": int(cfg["first_level"]) + bought * int(cfg["level_step"]),
	}


## Mua bằng tiền cần đủ cấp; kim cương cho mở sớm.
static func buy_slot(data: SaveData, kind: String, with_gems: bool,
		balance: Dictionary) -> Result:
	if kind == "garage" and not has_garage(data):
		return Result.NO_GARAGE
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
