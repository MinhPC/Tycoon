class_name MarketSystem
## Luật mua bán ở Chợ xe, thao tác trên SaveData.

enum Result { OK, NOT_FOUND, NO_MONEY, NO_SLOT, ALREADY_DONE }


static func find_listing(data: SaveData, uid: String) -> CarInstance:
	for car: CarInstance in data.market:
		if car.uid == uid:
			return car
	return null


static func count_in_state(data: SaveData, state: CarInstance.State) -> int:
	return data.cars.filter(func(c: CarInstance) -> bool: return c.state == state).size()


static func inspect_fee(base_price: int, balance: Dictionary) -> int:
	return roundi(base_price * float(balance["listing"]["inspect_fee_ratio"]))


## Trừ chỉ số theo lỗi ẩn, chỉ một lần.
static func reveal_defect(car: CarInstance, balance: Dictionary) -> void:
	if car.hidden_defect.is_empty() or car.defect_revealed:
		return
	for defect: Dictionary in balance["defects"]:
		if defect["id"] == car.hidden_defect:
			var part: String = defect["part"]
			car.set(part, maxf(0.0, float(car.get(part)) - float(defect["penalty"])))
	car.defect_revealed = true


static func inspect(data: SaveData, uid: String, base_price: int, balance: Dictionary) -> Result:
	var car := find_listing(data, uid)
	if car == null:
		return Result.NOT_FOUND
	if car.inspected:
		return Result.ALREADY_DONE
	var fee := inspect_fee(base_price, balance)
	if data.money < fee:
		return Result.NO_MONEY
	data.money -= fee
	car.inspected = true
	reveal_defect(car, balance)
	return Result.OK


## Xe mua về vào gara; chưa có gara thì rao bán luôn ở bãi. Lỗi ẩn lộ ra khi nhận xe.
static func buy(data: SaveData, uid: String, balance: Dictionary, now: int = 0) -> Result:
	var car := find_listing(data, uid)
	if car == null:
		return Result.NOT_FOUND
	var street := not ProgressionSystem.has_garage(data)
	var place := CarInstance.State.IN_SHOWROOM if street else CarInstance.State.IN_GARAGE
	if count_in_state(data, place) >= (data.showroom_slots if street else data.garage_slots):
		return Result.NO_SLOT
	if data.money < car.purchase_price:
		return Result.NO_MONEY
	data.money -= car.purchase_price
	reveal_defect(car, balance)
	car.inspected = true
	car.state = place
	if street:
		car.next_offer_unix = now + CustomerSystem.interval(data, balance)
	car.bought_parts = car.snapshot_parts()
	data.market.erase(car)
	data.cars.append(car)
	return Result.OK


## Cũng làm mới nếu đồng hồ máy bị vặn lùi quá xa.
static func is_refresh_due(data: SaveData, now: int, balance: Dictionary) -> bool:
	var wait := data.market_refresh_unix - now
	return wait <= 0 or wait > int(balance["listing"]["refresh_seconds"])
