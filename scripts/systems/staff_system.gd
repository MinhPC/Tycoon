class_name StaffSystem
## Thuê và nâng cấp nhân viên. data.staff: id -> cấp.

enum Result { OK, MAXED, NO_LEVEL, NO_MONEY, NO_GARAGE }


static func level(data: SaveData, id: String) -> int:
	return int(data.staff.get(id, 0))


static func definition(config: Dictionary, id: String) -> Dictionary:
	for entry: Dictionary in config["staff"]:
		if entry["id"] == id:
			return entry
	return {}


## Tổng hiệu quả của nhân viên (cấp × hiệu quả mỗi cấp).
static func effect(data: SaveData, config: Dictionary, id: String) -> float:
	return level(data, id) * float(definition(config, id).get("effect", 0.0))


static func hire_cost(data: SaveData, config: Dictionary, id: String) -> int:
	var entry := definition(config, id)
	return roundi(float(entry["base_cost"]) * pow(float(entry["growth"]), level(data, id)))


static func hire(data: SaveData, config: Dictionary, id: String) -> Result:
	if not ProgressionSystem.has_garage(data):
		return Result.NO_GARAGE
	var entry := definition(config, id)
	if level(data, id) >= int(entry["max"]):
		return Result.MAXED
	if data.level < int(entry["unlock_level"]):
		return Result.NO_LEVEL
	var cost := hire_cost(data, config, id)
	if data.money < cost:
		return Result.NO_MONEY
	data.money -= cost
	data.staff[id] = level(data, id) + 1
	return Result.OK


## Cho nghỉ việc: không hoàn tiền thuê, hết phải trả lương.
static func dismiss(data: SaveData, id: String) -> void:
	data.staff.erase(id)


## Thợ rửa xe nâng cả giá thấp nhất lẫn cao nhất, bán hàng chỉ nâng giá cao nhất.
static func offer_bonus(data: SaveData, config: Dictionary) -> Vector2:
	var clean := effect(data, config, "washer")
	return Vector2(clean, clean + effect(data, config, "seller"))


## Giá tối thiểu nhân viên bán hàng tự chốt, tính theo tỉ lệ giá thị trường; 0 là không tự bán.
static func auto_sell_ratio(data: SaveData, config: Dictionary) -> float:
	var seller := level(data, "seller")
	if seller == 0:
		return 0.0
	return float(config["auto_sell_ratio"]) - 0.01 * (seller - 1)
