class_name OfflineCalc
## Thời gian vắng mặt. Tiền chỉ đến từ việc kinh doanh chạy trong thời gian đó.


## Số giây được tính; 0 nếu vắng chưa đủ lâu hoặc đồng hồ vặn lùi.
static func away_seconds(last_exit: int, now: int, balance: Dictionary) -> int:
	var cfg: Dictionary = balance["offline"]
	if last_exit <= 0:
		return 0
	var seconds := mini(now - last_exit, int(cfg["max_seconds"]))
	return seconds if seconds >= int(cfg["min_seconds"]) else 0
