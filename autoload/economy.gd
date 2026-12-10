extends Node
## Nơi duy nhất thay đổi tiền, kim cương, kinh nghiệm.

var balance: Dictionary = {}
## id -> CarModel
var models: Dictionary = {}

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	balance = DataLoader.load_json("res://data/balance.json")
	models = CarCatalog.load_models()
	_rng.randomize()
	var timer := Timer.new()
	timer.autostart = true
	timer.timeout.connect(finish_due_repairs)
	add_child(timer)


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
		EventBus.level_up.emit(data.level)
	if data.level >= max_level:
		data.xp = 0
	EventBus.xp_changed.emit(data.level, data.xp, xp_to_next())


func xp_to_next() -> int:
	return EconomyMath.xp_to_next(GameState.data.level, balance)


func claim_free_money() -> void:
	add_money(int(balance["free_reward"]["money"]))


func claim_free_gems() -> void:
	add_gems(int(balance["free_reward"]["gems"]))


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
	data.market = MarketGenerator.generate(models, data.level, balance, current_year(), _rng)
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
	var result := MarketSystem.buy(GameState.data, uid, balance)
	if result == MarketSystem.Result.OK:
		SaveManager.save_game()
		EventBus.money_changed.emit(GameState.data.money)
		EventBus.market_changed.emit()
		EventBus.cars_changed.emit()
	return result


static func now_unix() -> int:
	return int(Time.get_unix_time_from_system())


func repair_quote(car: CarInstance, part: String) -> Dictionary:
	return RepairSystem.quote(car, model_of(car).base_price, part, current_year(), balance)


func start_repair(uid: String, part: String) -> RepairSystem.Result:
	var car := RepairSystem.find_car(GameState.data, uid)
	if car == null:
		return RepairSystem.Result.NOT_FOUND
	var result := RepairSystem.start(GameState.data, uid, model_of(car).base_price, part,
			now_unix(), current_year(), balance)
	if result == RepairSystem.Result.OK:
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
		SaveManager.save_game()
		EventBus.gems_changed.emit(GameState.data.gems)
		EventBus.repair_done.emit(uid, part)
		EventBus.cars_changed.emit()
	return result


func finish_due_repairs() -> void:
	var done := RepairSystem.finish_due(GameState.data, now_unix())
	if done.is_empty():
		return
	SaveManager.save_game()
	for job in done:
		EventBus.repair_done.emit(job["uid"], job["part"])
	EventBus.cars_changed.emit()
