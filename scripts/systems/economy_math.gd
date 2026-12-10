class_name EconomyMath
## Công thức kinh tế thuần logic. Mọi hệ số lấy từ data/balance.json.


static func condition(car: CarInstance, balance: Dictionary) -> float:
	var total := 0.0
	var weights: Dictionary = balance["condition_weights"]
	for part: String in weights:
		total += float(weights[part]) * float(car.get(part))
	return total


static func age_factor(year: int, current_year: int, balance: Dictionary) -> float:
	var market: Dictionary = balance["market"]
	var age := maxi(0, current_year - year)
	return maxf(float(market["age_min"]), 1.0 - float(market["age_rate"]) * age)


static func km_factor(km: int, balance: Dictionary) -> float:
	var market: Dictionary = balance["market"]
	return maxf(float(market["km_min"]), 1.0 - km / float(market["km_divisor"]))


static func market_value(base_price: int, car: CarInstance, current_year: int, balance: Dictionary,
		mods_bonus: float = 0.0) -> int:
	var market: Dictionary = balance["market"]
	var quality := float(market["base_ratio"]) + float(market["condition_ratio"]) * condition(car, balance)
	return roundi(base_price * quality * age_factor(car.year, current_year, balance)
			* km_factor(car.km, balance) * (1.0 + mods_bonus))


## Chi phí sửa một hạng mục lên mức `target` (0..1).
static func repair_cost(base_price: int, car: CarInstance, part: String, target: float,
		current_year: int, balance: Dictionary) -> int:
	var gain := maxf(0.0, minf(target, 1.0) - float(car.get(part)))
	var value_gain := (base_price * float(balance["market"]["condition_ratio"])
			* float(balance["condition_weights"][part]) * gain
			* age_factor(car.year, current_year, balance) * km_factor(car.km, balance))
	return roundi(value_gain * float(balance["repair"]["cost_ratio"]))


## Kinh nghiệm cần để lên cấp kế tiếp.
static func xp_to_next(level: int, balance: Dictionary) -> int:
	var cfg: Dictionary = balance["level"]
	return roundi(float(cfg["xp_base"]) * pow(float(cfg["xp_growth"]), level - 1))
