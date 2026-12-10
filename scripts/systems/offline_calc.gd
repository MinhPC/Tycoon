class_name OfflineCalc
## Thời gian vắng mặt và thu nhập thụ động (tiền gửi xe, rửa xe dạo).


## {"seconds": int, "income": int}; rỗng nếu vắng chưa đủ lâu hoặc đồng hồ vặn lùi.
static func compute(last_exit: int, now: int, level: int, balance: Dictionary) -> Dictionary:
	var cfg: Dictionary = balance["offline"]
	if last_exit <= 0:
		return {}
	var seconds := mini(now - last_exit, int(cfg["max_seconds"]))
	if seconds < int(cfg["min_seconds"]):
		return {}
	@warning_ignore("integer_division")
	var income := seconds / 60 * int(cfg["income_per_minute_per_level"]) * level
	return {"seconds": seconds, "income": income}
