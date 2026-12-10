class_name MarketGenerator
## Sinh xe ngẫu nhiên cho Chợ xe.


static func generate(models: Dictionary, level: int, balance: Dictionary, current_year: int,
		rng: RandomNumberGenerator, discount: float = 0.0) -> Array[CarInstance]:
	var cfg: Dictionary = balance["listing"]
	var unlocked: Array[CarModel] = []
	for model: CarModel in models.values():
		if model.unlock_level <= level:
			unlocked.append(model)
	var cars: Array[CarInstance] = []
	if unlocked.is_empty():
		return cars
	for i in rng.randi_range(int(cfg["count_min"]), int(cfg["count_max"])):
		var model := unlocked[rng.randi_range(0, unlocked.size() - 1)]
		var car := create_listing(model, balance, current_year, rng)
		car.purchase_price = roundi(car.purchase_price * (1.0 - discount))
		cars.append(car)
	return cars


## Chỉ số lưu trên xe là bề ngoài; lỗi ẩn chỉ trừ vào chỉ số khi bị phát hiện.
## Khi còn rao bán, purchase_price là giá chủ xe đòi.
static func create_listing(model: CarModel, balance: Dictionary, current_year: int,
		rng: RandomNumberGenerator) -> CarInstance:
	var cfg: Dictionary = balance["listing"]
	var car := CarInstance.new()
	car.uid = "%x-%x" % [rng.randi(), rng.randi()]
	car.model_id = model.id
	var age := rng.randi_range(int(cfg["age_min"]), int(cfg["age_max"]))
	car.year = current_year - age
	car.km = age * rng.randi_range(int(cfg["km_per_year_min"]), int(cfg["km_per_year_max"]))
	for part: String in balance["condition_weights"]:
		car.set(part, snappedf(rng.randf_range(float(cfg["part_min"]), float(cfg["part_max"])), 0.01))
	car.color_index = rng.randi_range(0, maxi(0, model.colors.size() - 1))
	var defects: Array = balance["defects"]
	if rng.randf() < float(cfg["defect_chance"]):
		car.hidden_defect = defects[rng.randi_range(0, defects.size() - 1)]["id"]

	var real := CarInstance.from_dict(car.to_dict())
	MarketSystem.reveal_defect(real, balance)
	var value := EconomyMath.market_value(model.base_price, real, current_year, balance)
	car.purchase_price = roundi(
			value * rng.randf_range(float(cfg["price_min"]), float(cfg["price_max"])))
	return car
