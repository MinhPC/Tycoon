class_name AutomationSystem
## Nhân viên tự làm việc: môi giới mua xe, thợ sửa, bán hàng trưng bày và chốt giá tốt.
## Dùng chung cho lúc đang chơi và lúc vắng mặt, thời gian truyền vào qua `now`.
## `env`: {"models", "balance", "staff", "year", "rng"}, thêm "away" khi tính lúc vắng mặt.
## Tiền cộng/trừ ngay tại đây; kinh nghiệm và hiệu ứng do Economy lo.

const PARTS: Array[String] = ["engine", "body", "interior", "tires", "paint"]
## Nhân viên có việc tự làm, người chơi bật/tắt được.
const WORKERS: Array[String] = ["mechanic", "seller", "broker"]


## Chưa có quản lý, hoặc đang nợ lương và mặt bằng, thì không ai tự làm việc.
static func active(data: SaveData, id: String) -> bool:
	return data.manager and data.debt <= 0 and StaffSystem.level(data, id) > 0 and chosen(data, id)


## Người chơi có bật việc này không.
static func chosen(data: SaveData, id: String) -> bool:
	return bool(data.auto.get(id, true))


## Phần số tiền môi giới được phép dùng cho một chiếc.
static func budget(data: SaveData, balance: Dictionary) -> float:
	return float(data.auto.get("budget", balance["auto"]["default_budget"]))


static func next_budget(data: SaveData, balance: Dictionary) -> float:
	var choices: Array = balance["auto"]["budget_choices"]
	var current := budget(data, balance)
	for choice: float in choices:
		if choice > current + 0.001:
			return choice
	return float(choices[0])


## Số xe đang có (trong gara và trên sàn) chưa đủ phủ kín sàn trưng bày.
static func short_of_cars(data: SaveData) -> bool:
	return (MarketSystem.count_in_state(data, CarInstance.State.IN_GARAGE)
			+ MarketSystem.count_in_state(data, CarInstance.State.IN_SHOWROOM)) < data.showroom_slots


## Giây giữa hai lần môi giới mua, cấp cao thì mua dày hơn.
## `restock` = salon đang thiếu xe nên mua bù nhanh.
static func buy_cooldown(data: SaveData, balance: Dictionary, restock: bool = false) -> int:
	var cfg: Dictionary = balance["auto"]
	var level := maxi(1, StaffSystem.level(data, "broker"))
	return roundi(float(cfg["restock_seconds" if restock else "buy_cooldown_seconds"])
			/ (1.0 + float(cfg["buy_speedup_per_level"]) * (level - 1)))


static func empty_report() -> Dictionary:
	return {"repaired": [], "sold": [], "offers": [], "bought": [], "listed": 0, "started": 0,
			"spent": 0, "visits": 0, "deal": false, "costs": 0, "repaid": 0, "market_changed": false}


## Số việc đang chờ người chơi chốt: giá khách trả và xe môi giới xin mua.
static func pending_count(data: SaveData) -> int:
	var offers := data.cars.filter(func(c: CarInstance) -> bool:
		return c.state == CarInstance.State.IN_SHOWROOM and c.offer > 0).size()
	return offers + (0 if data.deal == null else 1)


static func accept_deal(data: SaveData, balance: Dictionary) -> MarketSystem.Result:
	if data.deal == null:
		return MarketSystem.Result.NOT_FOUND
	var car := data.deal
	data.market.append(car)
	var result := MarketSystem.buy(data, car.uid, balance)
	if result == MarketSystem.Result.OK:
		data.deal = null
	else:
		data.market.erase(car)
	return result


## Một lượt làm việc; ghi dồn kết quả vào `report`.
static func step(data: SaveData, now: int, env: Dictionary,
		report: Dictionary = empty_report()) -> Dictionary:
	var owed := data.debt
	var cost := CostSystem.tick(data, now, env["balance"], env["staff"], env.get("away", false))
	report["costs"] += cost
	report["repaid"] += owed + cost - data.debt
	report["repaired"].append_array(RepairSystem.finish_due(data, now))
	_list_marked(data, now, env, report)
	_serve_customers(data, now, env, report)
	if active(data, "seller"):
		_list_ready(data, now, env, report)
	if active(data, "mechanic"):
		_start_repairs(data, now, env, report)
	if active(data, "broker"):
		_buy(data, now, env, report)
	return report


static func _value(car: CarInstance, env: Dictionary) -> int:
	var model: CarModel = env["models"][car.model_id]
	return EconomyMath.market_value(model.base_price, car, env["year"], env["balance"])


## Chi phí sửa hết mọi hạng mục còn lại.
static func _full_repair_cost(car: CarInstance, env: Dictionary) -> int:
	var model: CarModel = env["models"][car.model_id]
	var total := 0
	for part in PARTS:
		if part != car.repair_part and not car.is_queued(part) and float(car.get(part)) < RepairSystem.FULL:
			total += EconomyMath.repair_cost(model.base_price, car, part, 1.0, env["year"],
					env["balance"])
	return total


## Khách tới trả giá. Có bán hàng thì giá tốt chốt ngay, giá lưng chừng giữ khách lại
## chờ người chơi chốt, giá thấp từ chối luôn. Không có thì giá nào cũng để người chơi quyết.
static func _serve_customers(data: SaveData, now: int, env: Dictionary,
		report: Dictionary) -> void:
	var values := {}
	for car: CarInstance in data.cars:
		if car.state == CarInstance.State.IN_SHOWROOM:
			values[car.uid] = _value(car, env)
	var arrived := CustomerSystem.tick(data, values, now, env["balance"], env["rng"],
			StaffSystem.offer_bonus(data, env["staff"]))
	var ratio := StaffSystem.auto_sell_ratio(data, env["staff"]) if active(data, "seller") else 0.0
	var cfg: Dictionary = env["balance"]["auto"]
	report["visits"] += arrived.size()
	for uid in arrived:
		var car := RepairSystem.find_car(data, uid)
		var price := car.offer
		if ratio <= 0.0:
			report["offers"].append(uid)
			continue
		if price < roundi(values[uid] * ratio):
			if price < roundi(values[uid] * float(cfg["ask_ratio"])):
				car.offer = 0
			else:
				car.next_offer_unix = now + int(cfg["ask_wait_seconds"])
				report["offers"].append(uid)
			continue
		var xp := CustomerSystem.sale_xp(price, price - car.capital(), env["balance"])
		if CustomerSystem.sell(data, uid, price) == CustomerSystem.Result.OK:
			data.money += price
			LoanSystem.repay(data, price, env["balance"])
			report["sold"].append({"uid": uid, "price": price, "xp": xp})


## Xe người chơi đã bấm "Sửa hết & lên sàn": xong việc thì lên sàn, sàn đầy thì chờ chỗ.
## Không cần nhân viên hay quản lý vì đây là lệnh của người chơi.
static func _list_marked(data: SaveData, now: int, env: Dictionary, report: Dictionary) -> void:
	for car: CarInstance in data.cars:
		if not car.auto_list or car.state != CarInstance.State.IN_GARAGE \
				or not car.repair_part.is_empty():
			continue
		if CustomerSystem.list_car(data, car.uid, now, env["balance"]) == CustomerSystem.Result.OK:
			report["listed"] += 1


## Đưa lên sàn xe đã sửa xong, hoặc xe mà thợ không còn đủ tiền sửa tiếp.
static func _list_ready(data: SaveData, now: int, env: Dictionary, report: Dictionary) -> void:
	for car: CarInstance in data.cars:
		if car.state != CarInstance.State.IN_GARAGE or car.hold or not car.repair_part.is_empty():
			continue
		if not _is_ready(data, car, env):
			continue
		if CustomerSystem.list_car(data, car.uid, now, env["balance"]) == CustomerSystem.Result.OK:
			report["listed"] += 1


static func _is_ready(data: SaveData, car: CarInstance, env: Dictionary) -> bool:
	var broken := PARTS.filter(func(part: String) -> bool:
		return float(car.get(part)) < RepairSystem.FULL)
	if broken.is_empty():
		return true
	if not active(data, "mechanic"):
		return false
	var model: CarModel = env["models"][car.model_id]
	return broken.all(func(part: String) -> bool:
		return EconomyMath.repair_cost(model.base_price, car, part, 1.0, env["year"],
				env["balance"]) > data.money)


static func _start_repairs(data: SaveData, now: int, env: Dictionary, report: Dictionary) -> void:
	var speed := StaffSystem.effect(data, env["staff"], "mechanic")
	for car: CarInstance in data.cars:
		if car.state != CarInstance.State.IN_GARAGE or not car.repair_part.is_empty():
			continue
		var model: CarModel = env["models"][car.model_id]
		for part in PARTS:
			var before := data.money
			if RepairSystem.start(data, car.uid, model.base_price, part, now, env["year"],
					env["balance"], speed) == RepairSystem.Result.OK:
				report["started"] += 1
				report["spent"] += before - data.money
				break


## Mua chiếc lãi nhất trong mức chi, luôn chừa đủ tiền sửa xe đang trong gara.
## Chiếc vượt mức chi mà lãi hơn hẳn thì không tự mua, đưa ra hỏi người chơi.
static func _buy(data: SaveData, now: int, env: Dictionary, report: Dictionary) -> void:
	var balance: Dictionary = env["balance"]
	# Đang chơi mà thiếu xe thì mua bù ngay; vắng mặt giữ nhịp thường để không phình tiền.
	var restock: bool = not env.get("away", false) and short_of_cars(data)
	var cooldown := buy_cooldown(data, balance, restock)
	# Đồng hồ máy bị vặn lùi thì không bắt chờ quá một lượt.
	data.next_auto_buy_unix = mini(data.next_auto_buy_unix, now + cooldown)
	if now < data.next_auto_buy_unix:
		return
	if MarketSystem.count_in_state(data, CarInstance.State.IN_GARAGE) >= data.garage_slots:
		return
	# Mua bù thì chợ vơi là làm mới luôn (làm mới vốn miễn phí).
	if MarketSystem.is_refresh_due(data, now, balance) \
			or (restock and data.market.size() < int(balance["listing"]["count_min"])):
		data.market = MarketGenerator.generate(env["models"], data.level, balance, env["year"],
				env["rng"], StaffSystem.effect(data, env["staff"], "broker"))
		data.market_refresh_unix = now + int(balance["listing"]["refresh_seconds"])
		report["market_changed"] = true

	var reserved := 0
	for car: CarInstance in data.cars:
		if car.state == CarInstance.State.IN_GARAGE:
			reserved += _full_repair_cost(car, env)
	# Chừa thêm vài kỳ mặt bằng và lương.
	reserved += (CostSystem.period_cost(data, balance, env["staff"])
			* int(balance["costs"]["reserve_periods"]))
	var spendable := data.money - reserved
	var limit := mini(int(data.money * budget(data, balance)), spendable)
	var best: CarInstance = null
	var best_gain := 0.0
	var best_profit := 0
	var costly: CarInstance = null
	var costly_profit := 0
	for car: CarInstance in data.market:
		var repair := _full_repair_cost(car, env)
		var total := car.purchase_price + repair
		if total > spendable or total <= 0:
			continue
		var fixed := CarInstance.from_dict(car.to_dict())
		for part in PARTS:
			fixed.set(part, 1.0)
		var profit := _value(fixed, env) - total
		if total > limit:
			if profit > costly_profit:
				costly = car
				costly_profit = profit
		elif float(profit) / total > best_gain:
			best = car
			best_gain = float(profit) / total
			best_profit = profit
	if data.deal == null and costly != null and costly_profit > best_profit:
		data.deal = costly
		data.market.erase(costly)
		data.next_auto_buy_unix = now + cooldown
		report["deal"] = true
		report["market_changed"] = true
		if best == costly:
			return
	if best == null:
		return
	var price := best.purchase_price
	if MarketSystem.buy(data, best.uid, balance) == MarketSystem.Result.OK:
		# Chiếc này vừa lấp đủ chỗ thì lượt sau về nhịp thường.
		data.next_auto_buy_unix = now + buy_cooldown(data, balance, restock and short_of_cars(data))
		report["spent"] += price
		report["bought"].append(best.uid)
		report["market_changed"] = true
