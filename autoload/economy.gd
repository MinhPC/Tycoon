extends Node
## Nơi duy nhất thay đổi tiền, kim cương, kinh nghiệm.

var balance: Dictionary = {}
## id -> CarModel
var models: Dictionary = {}

var quest_config: Dictionary = {}
var staff_config: Dictionary = {}
var achievement_config: Dictionary = {}

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	balance = DataLoader.load_json("res://data/balance.json")
	models = CarCatalog.load_models()
	_rng.randomize()
	quest_config = DataLoader.load_json("res://data/quests.json")
	staff_config = DataLoader.load_json("res://data/staff.json")
	achievement_config = DataLoader.load_json("res://data/achievements.json")
	var timer := Timer.new()
	timer.autostart = true
	timer.timeout.connect(_tick)
	add_child(timer)


func _tick() -> void:
	refresh_quests()
	run_business()
	run_staff()


func add_money(amount: int) -> void:
	assert(amount >= 0)
	GameState.data.money += amount
	EventBus.money_changed.emit(GameState.data.money)


func spend_money(amount: int) -> bool:
	assert(amount >= 0)
	if GameState.data.money < amount:
		return false
	GameState.data.money -= amount
	EventBus.money_changed.emit(GameState.data.money)
	return true


func add_gems(amount: int) -> void:
	assert(amount >= 0)
	GameState.data.gems += amount
	EventBus.gems_changed.emit(GameState.data.gems)


func spend_gems(amount: int) -> bool:
	assert(amount >= 0)
	if GameState.data.gems < amount:
		return false
	GameState.data.gems -= amount
	EventBus.gems_changed.emit(GameState.data.gems)
	return true


func add_xp(amount: int) -> void:
	assert(amount >= 0)
	var data := GameState.data
	var max_level := int(balance["level"]["max"])
	data.xp += amount
	while data.level < max_level and data.xp >= xp_to_next():
		data.xp -= xp_to_next()
		data.level += 1
		add_gems(int(balance["level"]["gems_per_level"]))
		EventBus.level_up.emit(data.level)
	if data.level >= max_level:
		data.xp = 0
	EventBus.xp_changed.emit(data.level, data.xp, xp_to_next())


func xp_to_next() -> int:
	return EconomyMath.xp_to_next(GameState.data.level, balance)


## Giây còn phải chờ để nhận kim cương miễn phí.
func free_gems_wait() -> int:
	var cooldown := int(balance["free_reward"]["cooldown_seconds"])
	var wait := GameState.data.free_gems_unix - now_unix()
	return wait if wait > 0 and wait <= cooldown else 0


func claim_free_gems() -> bool:
	if free_gems_wait() > 0:
		return false
	GameState.data.free_gems_unix = now_unix() + int(balance["free_reward"]["cooldown_seconds"])
	add_gems(int(balance["free_reward"]["gems"]))
	SaveManager.save_game()
	return true


func set_sound(on: bool) -> void:
	GameState.data.sound_on = on


func set_vibration(on: bool) -> void:
	GameState.data.vibration_on = on


func current_year() -> int:
	return int(Time.get_date_dict_from_system()["year"])


func model_of(car: CarInstance) -> CarModel:
	return models[car.model_id]


func estimate_value(car: CarInstance) -> int:
	return EconomyMath.market_value(model_of(car).base_price, car, current_year(), balance)


func inspect_fee(car: CarInstance) -> int:
	return MarketSystem.inspect_fee(model_of(car).base_price, balance)


func refresh_market_if_due() -> void:
	var now := int(Time.get_unix_time_from_system())
	if MarketSystem.is_refresh_due(GameState.data, now, balance):
		refresh_market()


func refresh_market() -> void:
	var data := GameState.data
	data.market = MarketGenerator.generate(models, data.level, balance, current_year(), _rng,
			StaffSystem.effect(data, staff_config, "broker"))
	data.market_refresh_unix = (int(Time.get_unix_time_from_system())
			+ int(balance["listing"]["refresh_seconds"]))
	SaveManager.save_game()
	EventBus.market_changed.emit()


func inspect_car(uid: String) -> MarketSystem.Result:
	var car := MarketSystem.find_listing(GameState.data, uid)
	if car == null:
		return MarketSystem.Result.NOT_FOUND
	var result := MarketSystem.inspect(GameState.data, uid, model_of(car).base_price, balance)
	if result == MarketSystem.Result.OK:
		SaveManager.save_game()
		EventBus.money_changed.emit(GameState.data.money)
		EventBus.market_changed.emit()
	return result


func buy_car(uid: String) -> MarketSystem.Result:
	var result := MarketSystem.buy(GameState.data, uid, balance, now_unix())
	if result == MarketSystem.Result.OK:
		GameState.data.add_stat("bought")
		SaveManager.save_game()
		EventBus.money_changed.emit(GameState.data.money)
		EventBus.market_changed.emit()
		EventBus.cars_changed.emit()
	return result


static func now_unix() -> int:
	return int(Time.get_unix_time_from_system())


func repair_quote(car: CarInstance, part: String) -> Dictionary:
	return RepairSystem.quote(car, model_of(car).base_price, part, current_year(), balance,
			_repair_speed_bonus())


func start_repair(uid: String, part: String) -> RepairSystem.Result:
	var car := RepairSystem.find_car(GameState.data, uid)
	if car == null:
		return RepairSystem.Result.NOT_FOUND
	var result := RepairSystem.start(GameState.data, uid, model_of(car).base_price, part,
			now_unix(), current_year(), balance, _repair_speed_bonus())
	if result == RepairSystem.Result.OK:
		SaveManager.save_game()
		EventBus.money_changed.emit(GameState.data.money)
		EventBus.cars_changed.emit()
	return result


func repair_all_quote(car: CarInstance) -> Dictionary:
	return RepairSystem.quote_all(car, model_of(car).base_price, current_year(), balance,
			_repair_speed_bonus())


func start_repair_all(uid: String, then_list: bool = false) -> RepairSystem.Result:
	var car := RepairSystem.find_car(GameState.data, uid)
	if car == null:
		return RepairSystem.Result.NOT_FOUND
	var result := RepairSystem.start_all(GameState.data, uid, model_of(car).base_price,
			now_unix(), current_year(), balance, _repair_speed_bonus())
	if result == RepairSystem.Result.OK:
		car.auto_list = then_list
		SaveManager.save_game()
		EventBus.money_changed.emit(GameState.data.money)
		EventBus.cars_changed.emit()
	return result


func repair_gem_cost(car: CarInstance) -> int:
	return RepairSystem.gem_cost(car, now_unix(), balance)


func speed_up_repair(uid: String) -> RepairSystem.Result:
	var car := RepairSystem.find_car(GameState.data, uid)
	if car == null:
		return RepairSystem.Result.NOT_FOUND
	var part := car.repair_part
	var result := RepairSystem.speed_up(GameState.data, uid, now_unix(), balance)
	if result == RepairSystem.Result.OK:
		_on_repaired()
		SaveManager.save_game()
		EventBus.gems_changed.emit(GameState.data.gems)
		EventBus.repair_done.emit(uid, part)
		EventBus.cars_changed.emit()
	return result


## Trả về số hạng mục vừa sửa xong.
func finish_due_repairs() -> int:
	var done := RepairSystem.finish_due(GameState.data, now_unix())
	if done.is_empty():
		return 0
	for job in done:
		_on_repaired()
	SaveManager.save_game()
	for job in done:
		EventBus.repair_done.emit(job["uid"], job["part"])
	EventBus.cars_changed.emit()
	return done.size()


func _on_repaired() -> void:
	GameState.data.add_stat("repairs")
	add_xp(int(balance["xp"]["per_repair"]))


func mark_washed(uid: String) -> void:
	var car := RepairSystem.find_car(GameState.data, uid)
	if car == null or car.wash_shown:
		return
	car.wash_shown = true
	SaveManager.save_game()


func list_car(uid: String) -> CustomerSystem.Result:
	return _after_car_move(CustomerSystem.list_car(GameState.data, uid, now_unix(), balance))


func unlist_car(uid: String) -> CustomerSystem.Result:
	return _after_car_move(CustomerSystem.unlist(GameState.data, uid))


func reject_offer(uid: String) -> CustomerSystem.Result:
	return _after_car_move(CustomerSystem.reject(GameState.data, uid, now_unix(), balance))


func _after_car_move(result: CustomerSystem.Result) -> CustomerSystem.Result:
	if result == CustomerSystem.Result.OK:
		SaveManager.save_game()
		EventBus.cars_changed.emit()
	return result


func quick_sell_price(car: CarInstance) -> int:
	return CustomerSystem.quick_price(estimate_value(car), balance)


## uid các xe đang bị trả giá lỗ mà vẫn đáng chờ khách khác.
func poor_offers() -> Array:
	var uids: Array = []
	for car: CarInstance in GameState.data.cars:
		if CustomerSystem.is_poor_offer(car, estimate_value(car), balance):
			uids.append(car.uid)
	return uids


## Bán cho khách đang trả giá.
func sell_to_customer(uid: String) -> CustomerSystem.Result:
	var car := RepairSystem.find_car(GameState.data, uid)
	if car == null or car.state != CarInstance.State.IN_SHOWROOM:
		return CustomerSystem.Result.NOT_FOUND
	if car.offer <= 0:
		return CustomerSystem.Result.NO_OFFER
	return _sell(car, car.offer)


## Bán ngay cho thương lái, rẻ hơn khách lẻ.
func quick_sell(uid: String) -> CustomerSystem.Result:
	var car := RepairSystem.find_car(GameState.data, uid)
	if car == null:
		return CustomerSystem.Result.NOT_FOUND
	return _sell(car, quick_sell_price(car))


## `announce` = false khi bán lúc vắng mặt, để không dồn hiệu ứng.
func _sell(car: CarInstance, price: int, announce: bool = true) -> CustomerSystem.Result:
	var profit := price - car.capital()
	var result := CustomerSystem.sell(GameState.data, car.uid, price)
	if result != CustomerSystem.Result.OK:
		return result
	add_money(price)
	if LoanSystem.repay(GameState.data, price, balance) > 0:
		EventBus.money_changed.emit(GameState.data.money)
	add_xp(CustomerSystem.sale_xp(price, profit, balance))
	SaveManager.save_game()
	if announce:
		EventBus.car_sold.emit(car.uid, price)
	EventBus.cars_changed.emit()
	return result


## Một lượt khách tới và nhân viên làm việc.
func run_staff() -> void:
	_apply_staff_work(AutomationSystem.step(GameState.data, now_unix(), _staff_env()), true)


func _staff_env() -> Dictionary:
	return {"models": models, "balance": balance, "staff": staff_config, "year": current_year(),
			"rng": _rng}


## Cộng kinh nghiệm, lưu và báo cho giao diện. `announce` = false khi tổng kết lúc vắng mặt.
func _apply_staff_work(work: Dictionary, announce: bool) -> void:
	var cars_changed: bool = (work["listed"] + work["started"] + work["repaired"].size()
			+ work["sold"].size() + work["bought"].size()) > 0
	if cars_changed or work["market_changed"]:
		for job: Dictionary in work["repaired"]:
			_on_repaired()
		for sale: Dictionary in work["sold"]:
			add_xp(sale["xp"])
		for uid: String in work["bought"]:
			GameState.data.add_stat("bought")
		SaveManager.save_game()
		EventBus.money_changed.emit(GameState.data.money)
	if announce:
		for job: Dictionary in work["repaired"]:
			EventBus.repair_done.emit(job["uid"], job["part"])
		for sale: Dictionary in work["sold"]:
			EventBus.car_sold.emit(sale["uid"], sale["price"])
		for uid: String in work["bought"]:
			EventBus.staff_bought.emit(uid)
	# Trả nợ cũ cũng trừ tiền dù kỳ này không phát sinh chi phí.
	if work["costs"] > 0 or work["repaid"] > 0:
		SaveManager.save_game()
		EventBus.money_changed.emit(GameState.data.money)
		if announce and work["costs"] > 0:
			EventBus.costs_paid.emit(work["costs"])
	if announce and (work["visits"] > 0 or work["deal"]):
		EventBus.inbox_changed.emit()
	if work["market_changed"]:
		EventBus.market_changed.emit()
	if cars_changed:
		EventBus.cars_changed.emit()
	if announce:
		for uid: String in work["offers"]:
			EventBus.offer_received.emit(uid)


func rent_per_hour() -> int:
	return CostSystem.rent_per_hour(GameState.data, balance)


func salaries_per_hour() -> int:
	return CostSystem.salaries_per_hour(GameState.data, staff_config)


func dismiss_staff(id: String) -> void:
	StaffSystem.dismiss(GameState.data, id)
	SaveManager.save_game()
	EventBus.cars_changed.emit()


## Đồng ý hoặc bỏ chiếc xe môi giới xin mua.
func accept_deal() -> MarketSystem.Result:
	var result := AutomationSystem.accept_deal(GameState.data, balance)
	if result == MarketSystem.Result.OK:
		GameState.data.add_stat("bought")
		SaveManager.save_game()
		EventBus.money_changed.emit(GameState.data.money)
		EventBus.cars_changed.emit()
		EventBus.inbox_changed.emit()
	return result


func reject_deal() -> void:
	GameState.data.deal = null
	SaveManager.save_game()
	EventBus.inbox_changed.emit()


func set_auto(id: String, on: bool) -> void:
	GameState.data.auto[id] = on
	SaveManager.save_game()


func cycle_auto_budget() -> void:
	GameState.data.auto["budget"] = AutomationSystem.next_budget(GameState.data, balance)
	SaveManager.save_game()


## Thu tiền chi nhánh, bán xe mới và xe tự sản xuất.
func run_business() -> Dictionary:
	var report := BusinessSystem.tick(GameState.data, now_unix(), local_day(), balance, models)
	if report["income"] > 0:
		EventBus.money_changed.emit(GameState.data.money)
	if report["sold"] > 0:
		SaveManager.save_game()
		EventBus.business_changed.emit()
	if BusinessSystem.check_goal(GameState.data, balance):
		SaveManager.save_game()
		EventBus.business_changed.emit()
	return report


func hire_manager() -> BusinessSystem.Result:
	return _after_business(BusinessSystem.hire_manager(GameState.data, balance))


func open_branch(id: String) -> BusinessSystem.Result:
	run_business()
	return _after_business(BusinessSystem.open_branch(GameState.data, id, now_unix(), balance))


func open_dealer() -> BusinessSystem.Result:
	return _after_business(BusinessSystem.open_dealer(GameState.data, balance))


func build_factory() -> BusinessSystem.Result:
	return _after_business(BusinessSystem.build_factory(GameState.data, balance))


func add_design(spec: Dictionary) -> BusinessSystem.Result:
	return _after_business(BusinessSystem.add_design(GameState.data, spec, balance))


func restock(kind: String, id: String) -> BusinessSystem.Result:
	return _after_business(BusinessSystem.restock(GameState.data, kind, id, now_unix(), local_day(),
			balance, models))


func _after_business(result: BusinessSystem.Result) -> BusinessSystem.Result:
	if result == BusinessSystem.Result.OK:
		SaveManager.save_game()
		EventBus.money_changed.emit(GameState.data.money)
		EventBus.business_changed.emit()
	return result


func upgrade_proposal() -> Dictionary:
	return BusinessSystem.upgrade_proposal(GameState.data, now_unix(), balance, staff_config)


func accept_upgrade() -> void:
	var proposal := upgrade_proposal()
	if proposal.is_empty():
		return
	if proposal["type"] == "staff":
		hire_staff(proposal["id"])
	else:
		buy_slot(proposal["id"], false)
	EventBus.inbox_changed.emit()


func snooze_upgrade() -> void:
	GameState.data.upgrade_snooze_unix = now_unix() + int(balance["manager"]["snooze_seconds"])
	SaveManager.save_game()
	EventBus.inbox_changed.emit()


func can_borrow() -> bool:
	return LoanSystem.can_borrow(GameState.data, balance)


func borrow() -> bool:
	if not LoanSystem.borrow(GameState.data, balance):
		return false
	SaveManager.save_game()
	EventBus.money_changed.emit(GameState.data.money)
	return true


func has_garage() -> bool:
	return ProgressionSystem.has_garage(GameState.data)


func garage_open_cost() -> int:
	return int(balance["garage"]["open_cost"])


func open_garage() -> ProgressionSystem.Result:
	var result := ProgressionSystem.open_garage(GameState.data, balance)
	if result == ProgressionSystem.Result.OK:
		SaveManager.save_game()
		EventBus.money_changed.emit(GameState.data.money)
		EventBus.cars_changed.emit()
	return result


func slot_offer(kind: String) -> Dictionary:
	return ProgressionSystem.slot_offer(GameState.data, kind, balance)


func buy_slot(kind: String, with_gems: bool) -> ProgressionSystem.Result:
	var result := ProgressionSystem.buy_slot(GameState.data, kind, with_gems, balance)
	if result == ProgressionSystem.Result.OK:
		SaveManager.save_game()
		EventBus.money_changed.emit(GameState.data.money)
		EventBus.gems_changed.emit(GameState.data.gems)
		EventBus.cars_changed.emit()
	return result


## Số ngày kể từ 1/1/1970 theo giờ máy.
func local_day() -> int:
	var bias := int(Time.get_time_zone_from_system()["bias"])
	return floori((now_unix() + bias * 60) / 86400.0)


func refresh_quests() -> void:
	if QuestSystem.refresh(GameState.data, local_day(), quest_config, _rng):
		SaveManager.save_game()
		EventBus.quests_changed.emit()


func claim_quest(scope: String, id: String) -> bool:
	return _give(QuestSystem.claim(GameState.data, quest_config, scope, id))


func claim_achievement(id: String) -> bool:
	return _give(AchievementSystem.claim(GameState.data, achievement_config, id))


func claim_collection(brand: String) -> bool:
	return _give(AchievementSystem.claim_collection(GameState.data, models, achievement_config,
			brand))


func _give(reward: Dictionary) -> bool:
	if reward.is_empty():
		return false
	add_money(int(reward["money"]))
	add_gems(int(reward["gems"]))
	add_xp(int(reward.get("xp", 0)))
	SaveManager.save_game()
	EventBus.quests_changed.emit()
	return true


## Phần thưởng đang chờ nhận: nhiệm vụ, thành tựu và bộ sưu tập.
func claimable_quests() -> int:
	return (QuestSystem.claimable_count(GameState.data, quest_config)
			+ AchievementSystem.claimable_count(GameState.data, models, achievement_config))


## Tính phần vắng mặt và cộng tiền ngay. Trả về {} nếu không có gì để báo.
func collect_offline() -> Dictionary:
	var seconds := OfflineCalc.away_seconds(SaveManager.away_since, now_unix(), balance)
	SaveManager.away_since = 0
	if seconds <= 0:
		finish_due_repairs()
		return {}
	var report := {"seconds": seconds}
	var money_before := GameState.data.money
	report["business"] = run_business()["income"]
	var work := _work_while_away(seconds)
	report["repairs"] = work["repaired"].size()
	report["bought"] = work["bought"].size()
	report["spent"] = work["spent"]
	report["costs"] = work["costs"]
	report["sales"] = work["sold"].size()
	report["sales_income"] = 0
	for sale: Dictionary in work["sold"]:
		report["sales_income"] += sale["price"]
	_apply_staff_work(work, false)
	report["repairs"] += finish_due_repairs()
	report["net"] = GameState.data.money - money_before
	report["pending"] = AutomationSystem.pending_count(GameState.data)
	report["debt"] = GameState.data.debt
	SaveManager.save_game()
	EventBus.inbox_changed.emit()
	# Không có gì xảy ra thì khỏi làm phiền người chơi.
	var keys := ["business", "repairs", "sales", "bought", "pending", "costs", "debt"]
	if keys.all(func(key: String) -> bool: return report[key] == 0):
		return {}
	return report


## Chạy lại quãng thời gian vắng mặt theo từng bước, như đang có mặt.
func _work_while_away(seconds: int) -> Dictionary:
	var work := AutomationSystem.empty_report()
	var env := _staff_env()
	env["away"] = true
	var step := int(balance["auto"]["offline_step_seconds"])
	var now := now_unix()
	for time in range(now - seconds, now + 1, step):
		AutomationSystem.step(GameState.data, time, env, work)
	# Việc chờ chốt được đếm lại ở cuối, không báo từng lượt.
	work["offers"].clear()
	return work


func _repair_speed_bonus() -> float:
	return StaffSystem.effect(GameState.data, staff_config, "mechanic")


func hire_staff(id: String) -> StaffSystem.Result:
	var result := StaffSystem.hire(GameState.data, staff_config, id)
	if result == StaffSystem.Result.OK:
		SaveManager.save_game()
		EventBus.money_changed.emit(GameState.data.money)
		EventBus.cars_changed.emit()
	return result
