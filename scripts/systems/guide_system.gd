class_name GuideSystem
## Gợi ý "việc tiếp theo"; các bước đầu cũng là hướng dẫn tân thủ.

enum Action { NONE, BUY, REPAIR, LIST, SELL, WAIT, CLAIM, OPEN_GARAGE, BORROW, REJECT }


## Chưa có gara chỉ có 3 bước: mua, bán, nhận thưởng.
static func tutorial_total(data: SaveData) -> int:
	return 5 if ProgressionSystem.has_garage(data) else 3


## Bước hướng dẫn hiện tại, trả 0 khi đã xong.
static func tutorial_step(data: SaveData) -> int:
	if data.stat("claimed") > 0:
		return 0
	if not ProgressionSystem.has_garage(data):
		if data.stat("sold") > 0:
			return 3
		return 2 if MarketSystem.count_in_state(data, CarInstance.State.IN_SHOWROOM) > 0 else 1
	if data.stat("sold") > 0:
		return 5
	if MarketSystem.count_in_state(data, CarInstance.State.IN_SHOWROOM) > 0:
		return 4
	if MarketSystem.count_in_state(data, CarInstance.State.IN_GARAGE) > 0:
		return 2 if data.stat("repairs") == 0 else 3
	return 1


static func next_action(data: SaveData, claimable: int, garage_cost: int = 0,
		can_borrow: bool = false, poor: Array = []) -> Action:
	# Hết vốn thì việc duy nhất làm được là đi vay.
	if can_borrow:
		return Action.BORROW
	if not ProgressionSystem.has_garage(data):
		return _street_action(data, claimable, garage_cost, poor)
	match tutorial_step(data):
		1:
			return Action.BUY
		2:
			return Action.WAIT if _is_repairing(data) else Action.REPAIR
		3:
			return Action.WAIT if _is_repairing(data) else Action.LIST
		4:
			return _offer_action(data, poor)
		5:
			if claimable > 0:
				return Action.CLAIM
	if claimable > 0:
		return Action.CLAIM
	if _offer_action(data, poor) != Action.WAIT:
		return _offer_action(data, poor)
	var in_garage := 0
	var showroom_free := (MarketSystem.count_in_state(data, CarInstance.State.IN_SHOWROOM)
			< data.showroom_slots)
	for car: CarInstance in data.cars:
		if car.state != CarInstance.State.IN_GARAGE:
			continue
		in_garage += 1
		if not car.repair_part.is_empty():
			continue
		if is_damaged(car):
			return Action.REPAIR
		if showroom_free:
			return Action.LIST
	if in_garage < data.garage_slots:
		return Action.BUY
	return Action.NONE


static func _street_action(data: SaveData, claimable: int, garage_cost: int,
		poor: Array) -> Action:
	var shown := MarketSystem.count_in_state(data, CarInstance.State.IN_SHOWROOM)
	match tutorial_step(data):
		1:
			return Action.BUY
		2:
			return _offer_action(data, poor)
	if claimable > 0:
		return Action.CLAIM
	var offer := _offer_action(data, poor)
	if offer == Action.SELL:
		return offer
	# Đủ tiền mở gara thì việc đó quan trọng hơn một lượt khách trả thấp.
	if offer == Action.REJECT and not (garage_cost > 0 and data.money >= garage_cost):
		return offer
	if garage_cost > 0 and data.money >= garage_cost:
		return Action.OPEN_GARAGE
	return Action.BUY if shown < data.showroom_slots else Action.WAIT


static func is_damaged(car: CarInstance) -> bool:
	for value: float in car.snapshot_parts().values():
		if value < RepairSystem.FULL:
			return true
	return false


## SELL nếu có giá đáng bán, REJECT nếu chỉ toàn giá nên từ chối (`poor`), không thì WAIT.
static func _offer_action(data: SaveData, poor: Array) -> Action:
	var action := Action.WAIT
	for car: CarInstance in data.cars:
		if car.state != CarInstance.State.IN_SHOWROOM or car.offer <= 0:
			continue
		if car.uid not in poor:
			return Action.SELL
		action = Action.REJECT
	return action


static func _is_repairing(data: SaveData) -> bool:
	return data.cars.any(func(c: CarInstance) -> bool: return not c.repair_part.is_empty())
