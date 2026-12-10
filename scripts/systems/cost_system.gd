class_name CostSystem
## Chi phí vận hành: thuê mặt bằng theo số slot, lương theo cấp nhân viên.
## Trả theo kỳ; không đủ tiền thì ghi nợ, đang nợ thì nhân viên ngừng việc và ngừng tính lương.


static func rent_per_hour(data: SaveData, balance: Dictionary) -> int:
	# Bán trực tiếp ngoài bãi thì chưa phải thuê mặt bằng.
	if not ProgressionSystem.has_garage(data):
		return 0
	return int(balance["costs"]["rent_per_slot_hour"]) * (data.garage_slots + data.showroom_slots)


static func salary_per_hour(data: SaveData, config: Dictionary, id: String) -> int:
	return int(StaffSystem.definition(config, id).get("salary", 0)) * StaffSystem.level(data, id)


static func salaries_per_hour(data: SaveData, config: Dictionary) -> int:
	var total := 0
	for entry: Dictionary in config["staff"]:
		total += salary_per_hour(data, config, entry["id"])
	return total


## Tiền phải trả cho một kỳ.
static func period_cost(data: SaveData, balance: Dictionary, config: Dictionary,
		away: bool = false) -> int:
	var hourly := rent_per_hour(data, balance)
	# Chưa có quản lý thì lúc vắng mặt không ai làm việc, nên không tính lương.
	if data.debt <= 0 and (data.manager or not away):
		hourly += salaries_per_hour(data, config)
		if data.manager:
			hourly += int(balance["manager"]["salary"])
	return roundi(hourly * float(balance["costs"]["period_seconds"]) / 3600.0)


## Trả nợ cũ khi có tiền, rồi thu các kỳ đã đến hạn. Trả về tổng chi phí phát sinh.
static func tick(data: SaveData, now: int, balance: Dictionary, config: Dictionary,
		away: bool = false) -> int:
	_repay(data)
	var period := int(balance["costs"]["period_seconds"])
	# Game mới, hoặc vắng quá lâu: tính từ bây giờ, không truy thu.
	if data.next_cost_unix <= 0 or data.next_cost_unix < now - period:
		data.next_cost_unix = now + period
	# Đồng hồ máy bị vặn lùi thì không bắt chờ quá một kỳ.
	data.next_cost_unix = mini(data.next_cost_unix, now + period)
	var total := 0
	while now >= data.next_cost_unix:
		var cost := period_cost(data, balance, config, away)
		data.debt += cost
		total += cost
		_repay(data)
		data.next_cost_unix += period
	return total


static func _repay(data: SaveData) -> void:
	var paid := mini(data.debt, data.money)
	data.money -= paid
	data.debt -= paid
