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
		if now >= car.repair_end_unix:
			done.append({"uid": car.uid, "part": car.repair_part})
			_complete(car)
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
	_complete(car)
	return Result.OK


static func _complete(car: CarInstance) -> void:
	car.set(car.repair_part, 1.0)
	car.repair_part = ""
	car.repair_start_unix = 0
	car.repair_end_unix = 0
