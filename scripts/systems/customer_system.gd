class_name CustomerSystem
## Khách xem xe trên sàn, trả giá và mua. Thời gian tính bằng đồng hồ thật.

enum Result { OK, NOT_FOUND, NO_SLOT, NO_OFFER, BUSY }


static func list_car(data: SaveData, uid: String, now: int, balance: Dictionary) -> Result:
	var car := RepairSystem.find_car(data, uid)
	if car == null or car.state != CarInstance.State.IN_GARAGE:
		return Result.NOT_FOUND
	if not car.repair_part.is_empty():
		return Result.BUSY
	if MarketSystem.count_in_state(data, CarInstance.State.IN_SHOWROOM) >= data.showroom_slots:
		return Result.NO_SLOT
	car.state = CarInstance.State.IN_SHOWROOM
	car.hold = false
	car.auto_list = false
	car.offer = 0
	car.next_offer_unix = now + interval(data, balance)
	return Result.OK


static func unlist(data: SaveData, uid: String) -> Result:
	var car := RepairSystem.find_car(data, uid)
	if car == null or car.state != CarInstance.State.IN_SHOWROOM:
		return Result.NOT_FOUND
	if MarketSystem.count_in_state(data, CarInstance.State.IN_GARAGE) >= data.garage_slots:
		return Result.NO_SLOT
	car.state = CarInstance.State.IN_GARAGE
	car.hold = true
	car.auto_list = false
	car.offer = 0
	car.next_offer_unix = 0
	return Result.OK


static func reject(data: SaveData, uid: String, now: int, balance: Dictionary) -> Result:
	var car := RepairSystem.find_car(data, uid)
	if car == null or car.state != CarInstance.State.IN_SHOWROOM:
		return Result.NOT_FOUND
	if car.offer <= 0:
		return Result.NO_OFFER
	car.offer = 0
	car.next_offer_unix = now + interval(data, balance)
	return Result.OK


## Giây giữa hai lượt khách; bán càng nhiều (danh tiếng) khách tới càng nhanh.
static func interval(data: SaveData, balance: Dictionary) -> int:
	var cfg: Dictionary = balance["customer"]
	var cut := float(cfg["interval_cut_per_sale"]) * data.stat("sold")
	return maxi(int(cfg["min_interval_seconds"]),
			roundi(float(cfg["interval_seconds"]) * (1.0 - cut)))


static func make_offer(value: int, balance: Dictionary, rng: RandomNumberGenerator,
		bonus: Vector2 = Vector2.ZERO) -> int:
	var cfg: Dictionary = balance["customer"]
	return roundi(value * rng.randf_range(
			float(cfg["offer_min"]) + bonus.x, float(cfg["offer_max"]) + bonus.y))


## Khách mới thay giá của khách cũ. `values`: uid -> giá thị trường.
## Trả về uid các xe vừa có khách.
static func tick(data: SaveData, values: Dictionary, now: int, balance: Dictionary,
		rng: RandomNumberGenerator, bonus: Vector2 = Vector2.ZERO) -> Array[String]:
	var arrived: Array[String] = []
	var wait := interval(data, balance)
	for car: CarInstance in data.cars:
		if car.state != CarInstance.State.IN_SHOWROOM:
			continue
		# Đồng hồ máy bị vặn lùi thì không bắt chờ quá một lượt.
		# Khách đang chờ chủ chốt giá được ở lại lâu hơn một lượt.
		var longest := wait
		if car.offer > 0:
			longest = maxi(wait, int(balance["auto"]["ask_wait_seconds"]))
		car.next_offer_unix = mini(car.next_offer_unix, now + longest)
		if now >= car.next_offer_unix:
			car.offer = make_offer(values[car.uid], balance, rng, bonus)
			# Chưa bán được chiếc nào thì khách phải trả có lãi, để người mới không bị lỗ ngay.
			if data.stat("sold") == 0:
				car.offer = maxi(car.offer, roundi(car.capital()
						* float(balance["customer"]["first_sale_min_margin"])))
			car.next_offer_unix = now + wait
			arrived.append(car.uid)
	return arrived


## Giá đang lỗ, nhưng vốn còn gần giá thị trường nên chờ khách khác vẫn có cơ hội có lãi.
static func is_poor_offer(car: CarInstance, value: int, balance: Dictionary) -> bool:
	return (car.state == CarInstance.State.IN_SHOWROOM and car.offer > 0
			and car.offer < car.capital()
			and car.capital() <= value * float(balance["customer"]["worth_waiting_ratio"]))


static func quick_price(value: int, balance: Dictionary) -> int:
	return roundi(value * float(balance["customer"]["quick_sell_ratio"]))


static func sale_xp(price: int, profit: int, balance: Dictionary) -> int:
	var cfg: Dictionary = balance["xp"]
	@warning_ignore("integer_division")
	return price / int(cfg["price_per_point"]) + maxi(0, profit) / int(cfg["profit_per_point"])


## Xe bán đi được xoá khỏi save, chỉ giữ số liệu. Tiền do Economy cộng.
static func sell(data: SaveData, uid: String, price: int) -> Result:
	var car := RepairSystem.find_car(data, uid)
	if car == null:
		return Result.NOT_FOUND
	if not car.repair_part.is_empty():
		return Result.BUSY
	data.add_stat("sold")
	data.add_stat("profit", price - car.capital())
	data.sold_models[car.model_id] = int(data.sold_models.get(car.model_id, 0)) + 1
	car.state = CarInstance.State.SOLD
	data.cars.erase(car)
	return Result.OK
