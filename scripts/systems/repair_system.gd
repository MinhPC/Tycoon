class_name RepairSystem
## Luật sửa xe trong gara. Mỗi xe sửa một hạng mục tại một thời điểm.
## Thời gian tính bằng đồng hồ thật nên vẫn chạy khi thoát game.

enum Result { OK, NOT_FOUND, BUSY, NOTHING_TO_FIX, NO_MONEY, NOT_REPAIRING, NO_GEMS }

const FULL := 0.999


static func find_car(data: SaveData, uid: String) -> CarInstance:
	for car: CarInstance in data.cars:
		if car.uid == uid:
			return car
	return null


## Trả về {"cost": int, "seconds": int} để sửa hạng mục lên 100%.
static func quote(car: CarInstance, base_price: int, part: String, current_year: int,
		balance: Dictionary, speed_bonus: float = 0.0) -> Dictionary:
	var cfg: Dictionary = balance["repair"]
	var cost := EconomyMath.repair_cost(base_price, car, part, 1.0, current_year, balance)
	var seconds := maxi(int(cfg["min_seconds"]), ceili(
			cost / (float(cfg["speed_per_second"]) * (1.0 + speed_bonus))))
	return {"cost": cost, "seconds": seconds}


static func start(data: SaveData, uid: String, base_price: int, part: String, now: int,
		current_year: int, balance: Dictionary, speed_bonus: float = 0.0) -> Result:
	var car := find_car(data, uid)
	if car == null or car.state != CarInstance.State.IN_GARAGE:
		return Result.NOT_FOUND
	if not car.repair_part.is_empty():
		return Result.BUSY
	if float(car.get(part)) >= FULL:
		return Result.NOTHING_TO_FIX
	var offer := quote(car, base_price, part, current_year, balance, speed_bonus)
	if data.money < offer["cost"]:
		return Result.NO_MONEY
	data.money -= offer["cost"]
	car.repair_spent += offer["cost"]
	car.repair_part = part
	car.repair_start_unix = now
	car.repair_end_unix = now + offer["seconds"]
	return Result.OK


## Tổng tiền và thời gian để sửa hết xe: {"cost", "seconds", "jobs": [{"part", "seconds"}]}.
static func quote_all(car: CarInstance, base_price: int, current_year: int,
		balance: Dictionary, speed_bonus: float = 0.0) -> Dictionary:
	var total := {"cost": 0, "seconds": 0, "jobs": []}
	for part: String in balance["condition_weights"]:
		if float(car.get(part)) >= FULL:
			continue
		var offer := quote(car, base_price, part, current_year, balance, speed_bonus)
		total["cost"] += offer["cost"]
		total["seconds"] += offer["seconds"]
		total["jobs"].append({"part": part, "seconds": offer["seconds"]})
	return total


## Trả tiền một lần, các hạng mục được sửa nối tiếp nhau.
static func start_all(data: SaveData, uid: String, base_price: int, now: int,
		current_year: int, balance: Dictionary, speed_bonus: float = 0.0) -> Result:
	var car := find_car(data, uid)
	if car == null or car.state != CarInstance.State.IN_GARAGE:
		return Result.NOT_FOUND
	if not car.repair_part.is_empty():
		return Result.BUSY
	var total := quote_all(car, base_price, current_year, balance, speed_bonus)
	var jobs: Array = total["jobs"]
	if jobs.is_empty():
		return Result.NOTHING_TO_FIX
	if data.money < total["cost"]:
		return Result.NO_MONEY
	data.money -= total["cost"]
	car.repair_spent += total["cost"]
	car.repair_queue = jobs
	_start_next(car, now)
	return Result.OK


static func seconds_left(car: CarInstance, now: int) -> int:
	return maxi(0, car.repair_end_unix - now)


## Hoàn tất các việc đã đến giờ, trả về [{"uid", "part"}].
static func finish_due(data: SaveData, now: int) -> Array[Dictionary]:
	var done: Array[Dictionary] = []
	for car: CarInstance in data.cars:
		if car.repair_part.is_empty():
			continue
		# Đồng hồ máy bị vặn lùi: tính lại từ bây giờ để không phải chờ vô hạn.
		if now < car.repair_start_unix:
			car.repair_end_unix = now + (car.repair_end_unix - car.repair_start_unix)
			car.repair_start_unix = now
		# Vắng lâu thì cả hàng chờ có thể xong, việc sau bắt đầu khi việc trước kết thúc.
		while not car.repair_part.is_empty() and now >= car.repair_end_unix:
			done.append({"uid": car.uid, "part": car.repair_part})
			_complete(car, car.repair_end_unix)
	return done


## 1 kim cương cho mỗi 10 phút còn lại, làm tròn lên.
static func gem_cost(car: CarInstance, now: int, balance: Dictionary) -> int:
	var block := float(balance["repair"]["seconds_per_gem"])
	return maxi(1, ceili(seconds_left(car, now) / block))


static func speed_up(data: SaveData, uid: String, now: int, balance: Dictionary) -> Result:
	var car := find_car(data, uid)
	if car == null:
		return Result.NOT_FOUND
	if car.repair_part.is_empty():
		return Result.NOT_REPAIRING
	var gems := gem_cost(car, now, balance)
	if data.gems < gems:
		return Result.NO_GEMS
	data.gems -= gems
	_complete(car, now)
	return Result.OK


static func _complete(car: CarInstance, at: int) -> void:
	car.set(car.repair_part, 1.0)
	car.repair_part = ""
	car.repair_start_unix = 0
	car.repair_end_unix = 0
	_start_next(car, at)


static func _start_next(car: CarInstance, at: int) -> void:
	if car.repair_queue.is_empty():
		return
	var job: Dictionary = car.repair_queue.pop_front()
	car.repair_part = job["part"]
	car.repair_start_unix = at
	car.repair_end_unix = at + int(job["seconds"])
