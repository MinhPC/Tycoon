extends SceneTree
## Test logic thuần. Chạy: godot --headless -s tests/run_tests.gd

const SAVE_PATH := "user://test_save.json"

var _failures := 0
var _checks := 0
var _balance: Dictionary


func _init() -> void:
	_balance = DataLoader.load_json("res://data/balance.json")
	_test_condition_and_market()
	_test_street()
	_test_loan()
	_test_business()
	_test_repair_is_profitable()
	_test_money_format()
	_test_xp()
	_test_save_round_trip()
	_test_save_recovery()
	_test_migrate()
	_test_font_vietnamese()
	_test_catalog()
	_test_listings()
	_test_inspect_and_buy()
	_test_repair()
	_test_repair_all()
	_test_migrate_repair()
	_test_customers()
	_test_sell()
	_test_slots()
	_test_quests()
	_test_offline()
	_test_guide()
	_test_first_sale_and_poor_offer()
	_test_repair_then_list()
	_test_staff()
	_test_automation()
	_test_costs()
	_test_achievements()
	_test_import()
	SaveStore.delete(SAVE_PATH)
	print("%d kiểm tra, %d lỗi" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, name: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		printerr("LỖI: " + name)


func _car(level: float, year: int = 2026, km: int = 0) -> CarInstance:
	var car := CarInstance.new()
	car.year = year
	car.km = km
	for part: String in _balance["condition_weights"]:
		car.set(part, level)
	return car


func _test_condition_and_market() -> void:
	_check(is_equal_approx(EconomyMath.condition(_car(1.0), _balance), 1.0), "tổng trọng số bằng 1")
	_check(EconomyMath.market_value(100_000_000, _car(1.0), 2026, _balance) == 100_000_000,
			"xe hoàn hảo bằng giá gốc")
	_check(EconomyMath.market_value(100_000_000, _car(0.0), 2026, _balance) == 35_000_000,
			"xe nát còn 35%")
	_check(is_equal_approx(EconomyMath.age_factor(1950, 2026, _balance), 0.5), "sàn tuổi xe")
	_check(is_equal_approx(EconomyMath.km_factor(900_000, _balance), 0.6), "sàn số km")


func _test_repair_is_profitable() -> void:
	for old_car: CarInstance in [_car(0.3), _car(0.3, 2010, 300_000)]:
		for part: String in _balance["condition_weights"]:
			var before := EconomyMath.market_value(350_000_000, old_car, 2026, _balance)
			var cost := EconomyMath.repair_cost(350_000_000, old_car, part, 1.0, 2026, _balance)
			old_car.set(part, 1.0)
			var after := EconomyMath.market_value(350_000_000, old_car, 2026, _balance)
			_check(cost > 0 and after - before > cost, "sửa %s có lãi" % part)
			old_car.set(part, 0.3)
	_check(EconomyMath.repair_cost(350_000_000, _car(1.0), "engine", 1.0, 2026, _balance) == 0,
			"không tốn tiền khi đã tốt")


func _test_money_format() -> void:
	var cases := {
		0: "0 đ", 950: "950 đ", 500_000: "500k", 1_200_000: "1,2 tr", 350_000_000: "350 tr",
		999_999_999: "999,9 tr", 1_500_000_000: "1,5 tỷ", -2_000_000: "-2 tr",
	}
	for value: int in cases:
		_check(MoneyFormat.short(value) == cases[value],
				"định dạng %d -> %s" % [value, MoneyFormat.short(value)])


func _test_xp() -> void:
	_check(EconomyMath.xp_to_next(1, _balance) == 100, "xp cấp 1")
	_check(EconomyMath.xp_to_next(2, _balance) > 100, "xp tăng theo cấp")


## Game đã qua chặng bán dạo, đã mở gara.
func _garage_game() -> SaveData:
	var data := SaveData.new_game(_balance)
	ProgressionSystem.open_garage(data, _with_free_garage())
	return data


func _with_free_garage() -> Dictionary:
	var free := _balance.duplicate(true)
	free["garage"]["open_cost"] = 0
	return free


func _test_street() -> void:
	var data := SaveData.new_game(_balance)
	var cost := int(_balance["garage"]["open_cost"])
	_check(not ProgressionSystem.has_garage(data), "game mới chưa có gara")
	_check(CostSystem.rent_per_hour(data, _balance) == 0, "bán dạo không tốn mặt bằng")
	var config := DataLoader.load_json("res://data/staff.json")
	data.level = 5
	_check(StaffSystem.hire(data, config, "seller") == StaffSystem.Result.NO_GARAGE,
			"chưa có gara chưa thuê người")
	data.gems = 100
	_check(ProgressionSystem.buy_slot(data, "garage", true, _balance)
			== ProgressionSystem.Result.NO_GARAGE, "chưa có gara không mua thêm slot")
	for i in 3:
		var listing := _car(0.8)
		listing.uid = "d%d" % i
		listing.purchase_price = 50_000_000
		data.market.append(listing)
	_check(GuideSystem.tutorial_step(data) == 1 and GuideSystem.tutorial_total(data) == 3,
			"hướng dẫn mua")
	_check(MarketSystem.buy(data, "d0", _balance, 1000) == MarketSystem.Result.OK, "mua bán dạo")
	var car := data.cars[0]
	_check(car.state == CarInstance.State.IN_SHOWROOM and car.next_offer_unix == 1060,
			"mua xong rao bán luôn")
	_check(GuideSystem.next_action(data, 0, cost) == GuideSystem.Action.WAIT, "chờ khách ở bãi")
	car.offer = 1
	_check(GuideSystem.next_action(data, 0, cost) == GuideSystem.Action.SELL, "bán ở bãi")
	_check(CustomerSystem.unlist(data, "d0") == CustomerSystem.Result.NO_SLOT, "không có gara để cất")
	MarketSystem.buy(data, "d1", _balance, 1000)
	_check(MarketSystem.buy(data, "d2", _balance, 1000) == MarketSystem.Result.NO_SLOT, "bãi đầy")
	data.add_stat("sold")
	data.add_stat("claimed")
	car.offer = 0
	data.money = cost
	_check(GuideSystem.next_action(data, 0, cost) == GuideSystem.Action.OPEN_GARAGE, "gợi ý mở gara")
	var quests := DataLoader.load_json("res://data/quests.json")
	var rng := RandomNumberGenerator.new()
	var no_repairs := true
	for day in 50:
		QuestSystem.refresh(data, day * 7, quests, rng)
		for item in QuestSystem.list(data, quests):
			no_repairs = no_repairs and item["quest"]["stat"] != "repairs"
	_check(no_repairs, "chưa có gara không giao nhiệm vụ sửa")
	data.money = cost - 1
	_check(ProgressionSystem.open_garage(data, _balance) == ProgressionSystem.Result.NO_MONEY,
			"thiếu tiền mở gara")
	data.money = cost
	_check(ProgressionSystem.open_garage(data, _balance) == ProgressionSystem.Result.OK
			and data.money == 0 and data.garage_slots == 2, "mở gara")
	_check(ProgressionSystem.open_garage(data, _balance) == ProgressionSystem.Result.MAXED,
			"chỉ mở một lần")


func _test_loan() -> void:
	var data := _garage_game()
	var amount := int(_balance["loan"]["amount"])
	_check(not LoanSystem.borrow(data, _balance), "còn tiền thì không cho vay")
	data.money = 0
	data.debt = 10_000_000
	var car := _showroom_car(data, "v")
	_check(not LoanSystem.can_borrow(data, _balance), "còn xe thì không cho vay")
	data.cars.erase(car)
	_check(GuideSystem.next_action(data, 0, 0, LoanSystem.can_borrow(data, _balance))
			== GuideSystem.Action.BORROW, "gợi ý đi vay")
	_check(LoanSystem.borrow(data, _balance) and data.money == amount and data.debt == 0,
			"vay để làm lại")
	_check(data.loan == roundi((amount + 10_000_000) * 1.1), "nợ gồm lãi và mặt bằng treo")
	var owed := data.loan
	_check(LoanSystem.repay(data, 100_000_000, _balance) == 20_000_000
			and data.loan == owed - 20_000_000, "trả 20% tiền bán")
	var copy := SaveData.from_dict(data.to_dict(), _balance)
	_check(copy.loan == data.loan, "lưu nợ ngân hàng")
	data.loan = 5
	_check(LoanSystem.repay(data, 100_000_000, _balance) == 5 and data.loan == 0, "không trả dư")


func _test_business() -> void:
	var models := CarCatalog.load_models()
	var staff := DataLoader.load_json("res://data/staff.json")
	var data := _garage_game()
	data.money = 1_000_000_000_000
	var ok := BusinessSystem.Result.OK
	_check(BusinessSystem.hire_manager(data, _balance) == BusinessSystem.Result.LOCKED, "thiếu người")
	data.staff = {"mechanic": 1, "seller": 1, "broker": 1}
	_check(BusinessSystem.hire_manager(data, _balance) == BusinessSystem.Result.NO_LEVEL, "thiếu cấp")
	data.level = 12
	var before := data.money
	_check(BusinessSystem.can_advance(data, _balance) and data.money == before
			and not data.manager, "báo lên đời mà không trừ tiền")
	_check(BusinessSystem.open_dealer(data, _balance) == BusinessSystem.Result.LOCKED,
			"đại lý cần quản lý")
	_check(BusinessSystem.hire_manager(data, _balance) == ok and BusinessSystem.stage(data) == 3,
			"thuê quản lý")
	var rent := CostSystem.rent_per_hour(data, _balance)
	_check(CostSystem.period_cost(data, _balance, staff) == roundi((rent
			+ CostSystem.salaries_per_hour(data, staff) + 30_000_000) / 6.0), "lương quản lý")

	var proposal := BusinessSystem.upgrade_proposal(data, 1000, _balance, staff)
	_check(not proposal.is_empty() and proposal["cost"] <= data.money / 3, "đề xuất nâng cấp")
	data.upgrade_snooze_unix = 2000
	_check(BusinessSystem.upgrade_proposal(data, 1000, _balance, staff).is_empty(), "để sau")

	_check(BusinessSystem.build_factory(data, _balance) == BusinessSystem.Result.LOCKED,
			"nhà máy cần đại lý và chi nhánh")
	_check(BusinessSystem.open_branch(data, "downtown", 1000, _balance) == ok, "mở chi nhánh")
	_check(BusinessSystem.open_branch(data, "downtown", 1000, _balance)
			== BusinessSystem.Result.OWNED, "không mở hai lần")
	var money := data.money
	_check(BusinessSystem.tick(data, 4600, 0, _balance, models)["income"] == 1_000_000_000
			and data.money == money + 1_000_000_000, "chi nhánh lãi theo giờ")
	_check(BusinessSystem.tick(data, 4600, 0, _balance, models)["income"] == 0, "không thu hai lần")
	_check(BusinessSystem.tick(data, 1_000_000, 0, _balance, models)["income"] == 8_000_000_000,
			"vắng lâu tối đa 8 giờ")

	BusinessSystem.open_dealer(data, _balance)
	money = data.money
	_check(BusinessSystem.restock(data, "new", "vios", 1_000_000, 0, _balance, models) == ok
			and data.money == money - 4_025_000_000, "nhập 10 xe")
	var wait := BusinessSystem.sale_seconds(data, "new", "vios", 0, _balance, models)
	_check(wait == 60, "chi nhánh làm bán nhanh hơn")
	data.branch_unix = 1_000_000 + wait * 3
	money = data.money
	var report := BusinessSystem.tick(data, 1_000_000 + wait * 3, 0, _balance, models)
	_check(report["sold"] == 3 and data.money == money + 3 * 423_500_000, "bán dần theo thời gian")
	_check(int(BusinessSystem.line(data, "new", "vios")["count"]) == 7, "trừ tồn kho")
	for id: String in ["morning", "i10"]:
		BusinessSystem.restock(data, "new", id, 1_000_000, 0, _balance, models)
	_check(BusinessSystem.restock(data, "new", "accent", 1_000_000, 0, _balance, models)
			== BusinessSystem.Result.FULL, "tối đa 3 dòng")

	BusinessSystem.open_branch(data, "suburb", 1_000_000, _balance)
	_check(BusinessSystem.build_factory(data, _balance) == ok and BusinessSystem.stage(data) == 5,
			"xây nhà máy")
	var spec := {"name": "VX-1", "body": "suv", "engine": "electric", "trim": "standard",
			"tier": "mid"}
	_check(BusinessSystem.add_design(data, spec, _balance) == ok, "thiết kế xe")
	_check(BusinessSystem.unit_cost(data, "own", "d1", _balance, models) == 430_000_000
			and BusinessSystem.unit_price(data, "own", "d1", _balance, models) == 559_000_000,
			"giá thành và giá bán")
	var hot := BusinessSystem.sale_seconds(data, "own", "d1", 2, _balance, models)
	var cold := BusinessSystem.sale_seconds(data, "own", "d1", 0, _balance, models)
	_check(BusinessSystem.trend(2, _balance) == "suv" and hot < cold, "xu hướng bán nhanh hơn")
	_check(not BusinessSystem.check_goal(data, _balance), "chưa đạt đích")
	for i in 50:
		BusinessSystem.restock(data, "own", "d1", 2_000_000 + i * 10_000, 0, _balance, models)
		BusinessSystem.tick(data, 2_000_000 + i * 10_000 + 9_000, 0, _balance, models)
	_check(data.stat("own_sold") == 500 and BusinessSystem.check_goal(data, _balance)
			and BusinessSystem.stage(data) == 6, "thành tập đoàn")
	_check(not BusinessSystem.check_goal(data, _balance), "chỉ báo một lần")

	var text := JSON.stringify(data.to_dict())
	var copy := SaveData.parse_import(text, _balance, models)
	_check(copy != null and copy.won and copy.manager and copy.designs.size() == 1
			and copy.branches.size() == 2 and copy.lines.size() == data.lines.size(), "lưu kinh doanh")
	var bad: Dictionary = JSON.parse_string(text)
	bad["designs"][0]["body"] = "tau-ngam"
	_check(SaveData.parse_import(JSON.stringify(bad), _balance, models) == null, "chặn save lạ")
	var old := SaveData.from_dict({"schema_version": 8, "staff": {"seller": 1}}, _balance)
	_check(old.manager, "save cũ đã thuê người thì có sẵn quản lý")
	_check(not SaveData.from_dict({"schema_version": 8}, _balance).manager, "chưa thuê thì chưa")


func _test_save_round_trip() -> void:
	SaveStore.delete(SAVE_PATH)
	_check(_read()["status"] == SaveStore.Status.MISSING, "chưa có save")
	var data := _garage_game()
	data.money = 12_345_678_901
	var car := _car(0.5, 2018, 70_000)
	car.uid = "xe1"
	car.mods.append("mâm")
	data.cars.append(car)
	data.market.append(car)
	data.market_refresh_unix = 123
	_check(SaveStore.write(SAVE_PATH, data.to_dict()) == OK, "ghi save")
	var loaded := SaveData.from_dict(_read()["data"], _balance)
	_check(loaded.money == 12_345_678_901, "giữ số tiền lớn")
	_check(loaded.cars.size() == 1 and loaded.cars[0].to_dict() == car.to_dict(), "giữ xe")
	_check(loaded.market.size() == 1 and loaded.market_refresh_unix == 123, "giữ chợ xe")
	_check(SaveStore.write(SAVE_PATH, data.to_dict()) == OK, "ghi đè save cũ")


func _test_save_recovery() -> void:
	_write_raw(SAVE_PATH, "{hỏng")
	_check(_read()["status"] == SaveStore.Status.OK, "dùng bản dự phòng khi hỏng")
	_write_raw(SAVE_PATH + ".bak", "")
	_check(_read()["status"] == SaveStore.Status.CORRUPT, "báo hỏng khi không còn bản nào")
	_write_raw(SAVE_PATH, JSON.stringify({"schema_version": 999}))
	_check(_read()["status"] == SaveStore.Status.NEWER, "nhận ra save phiên bản mới")


func _test_migrate() -> void:
	var data := SaveData.from_dict({"money": 5}, _balance)
	_check(data.money == 5 and data.level == 1, "đọc save bản 0")
	var v1 := SaveData.from_dict({"schema_version": 1, "money": 7}, _balance)
	_check(v1.money == 7 and v1.market.is_empty(), "nâng save bản 1")
	_check(SaveData.migrate({})["schema_version"] == SaveData.SCHEMA_VERSION, "nâng phiên bản")


func _test_font_vietnamese() -> void:
	var font := ThemeDB.fallback_font
	var missing := ""
	for character in "ăâđêôơưạảấầẩẫậắằẳẵặẹẻẽếềểễệỉịọỏốồổỗộớờởỡợụủứừửữựỳỵỷỹĂÂĐÊÔƠƯỘỮ":
		if not font.has_char(character.unicode_at(0)):
			missing += character
	_check(missing.is_empty(), "font thiếu ký tự: " + missing)


func _read() -> Dictionary:
	return SaveStore.read(SAVE_PATH, SaveData.SCHEMA_VERSION)


func _write_raw(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)


func _test_catalog() -> void:
	var models := CarCatalog.load_models()
	_check(models.size() == 15, "đủ 15 mẫu xe")
	for model: CarModel in models.values():
		_check(model.base_price > 0 and not model.colors.is_empty(), "dữ liệu " + model.id)


func _test_listings() -> void:
	var models := CarCatalog.load_models()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var in_range := true
	var unlocked_only := true
	var price_ok := true
	var defects := 0
	for i in 200:
		var cars := MarketGenerator.generate(models, 1, _balance, 2026, rng)
		in_range = in_range and cars.size() >= 3 and cars.size() <= 6
		for car in cars:
			var model: CarModel = models[car.model_id]
			unlocked_only = unlocked_only and model.unlock_level <= 1
			var ratio := car.purchase_price / float(
					EconomyMath.market_value(model.base_price, car, 2026, _balance))
			price_ok = price_ok and ratio >= 0.749 and ratio <= 0.981
			defects += int(not car.hidden_defect.is_empty())
	_check(in_range, "chợ có 3-6 xe")
	_check(unlocked_only, "chỉ rao xe đã mở khoá")
	_check(price_ok, "giá rao 75-98% giá theo vẻ ngoài")
	_check(defects > 0, "có xe lỗi ẩn")


func _test_inspect_and_buy() -> void:
	var data := _garage_game()
	for i in 3:
		var car := _car(0.8)
		car.uid = "c%d" % i
		car.purchase_price = 100_000_000
		data.market.append(car)
	data.market[0].hidden_defect = "gearbox"
	var money := data.money
	_check(MarketSystem.inspect(data, "c0", 200_000_000, _balance) == MarketSystem.Result.OK,
			"xem kỹ")
	_check(data.money == money - 1_000_000, "trừ phí kiểm định")
	_check(is_equal_approx(data.market[0].engine, 0.35), "lỗi ẩn làm giảm máy")
	_check(MarketSystem.inspect(data, "c0", 200_000_000, _balance)
			== MarketSystem.Result.ALREADY_DONE, "không thu phí hai lần")
	_check(MarketSystem.buy(data, "c0", _balance) == MarketSystem.Result.OK, "mua xe")
	_check(is_equal_approx(data.cars[0].engine, 0.35), "lỗi không trừ hai lần")
	_check(data.cars[0].state == CarInstance.State.IN_GARAGE and data.market.size() == 2,
			"xe vào gara")
	data.money = 0
	_check(MarketSystem.buy(data, "c1", _balance) == MarketSystem.Result.NO_MONEY, "thiếu tiền")
	_check(data.market.size() == 2 and data.money == 0, "mua hụt không đổi gì")
	data.money = 500_000_000
	MarketSystem.buy(data, "c1", _balance)
	_check(MarketSystem.buy(data, "c2", _balance) == MarketSystem.Result.NO_SLOT, "gara đầy")
	_check(MarketSystem.buy(data, "khong-co", _balance) == MarketSystem.Result.NOT_FOUND,
			"xe không tồn tại")
	data.market_refresh_unix = 1000
	_check(MarketSystem.is_refresh_due(data, 1000, _balance), "đến giờ làm mới")
	_check(not MarketSystem.is_refresh_due(data, 900, _balance), "chưa đến giờ")
	_check(MarketSystem.is_refresh_due(data, -90_000, _balance), "đồng hồ vặn lùi")


func _owned_car(data: SaveData) -> CarInstance:
	var car := _car(0.5)
	car.uid = "g1"
	car.state = CarInstance.State.IN_GARAGE
	car.bought_parts = car.snapshot_parts()
	data.cars.append(car)
	return car


func _test_repair() -> void:
	var data := _garage_game()
	var car := _owned_car(data)
	var price := 350_000_000
	var offer := RepairSystem.quote(car, price, "engine", 2026, _balance)
	_check(offer["cost"] == 31_850_000 and offer["seconds"] == 133, "báo giá sửa máy")
	_check(RepairSystem.quote(car, 1_000_000, "tires", 2026, _balance)["seconds"] == 5,
			"thời gian tối thiểu")

	var money := data.money
	_check(RepairSystem.start(data, "g1", price, "engine", 1000, 2026, _balance)
			== RepairSystem.Result.OK, "bắt đầu sửa")
	_check(data.money == money - 31_850_000 and car.repair_spent == 31_850_000, "trừ tiền sửa")
	_check(RepairSystem.start(data, "g1", price, "body", 1000, 2026, _balance)
			== RepairSystem.Result.BUSY, "mỗi lúc một hạng mục")
	_check(RepairSystem.finish_due(data, 1132).is_empty(), "chưa xong")
	var loaded := SaveData.from_dict(
			JSON.parse_string(JSON.stringify(data.to_dict())), _balance)
	_check(loaded.cars[0].to_dict() == car.to_dict(), "lưu được việc đang sửa")
	var washed := CarInstance.from_dict({"wash_shown": true})
	_check(CarInstance.from_dict(washed.to_dict()).wash_shown
			and not CarInstance.from_dict({}).wash_shown, "lưu cờ đã rửa xe, save cũ coi như chưa rửa")
	_check(RepairSystem.finish_due(data, 1133).size() == 1, "đến giờ thì xong")
	_check(car.engine == 1.0 and car.repair_part.is_empty(), "máy lên 100%")
	_check(car.as_bought().engine == 0.5 and car.engine == 1.0, "giữ chỉ số trước sửa")
	_check(RepairSystem.start(data, "g1", price, "engine", 2000, 2026, _balance)
			== RepairSystem.Result.NOTHING_TO_FIX, "đã tốt thì không sửa")

	RepairSystem.start(data, "g1", price, "body", 5000, 2026, _balance)
	_check(RepairSystem.finish_due(data, 100).is_empty(), "đồng hồ vặn lùi chưa xong ngay")
	_check(RepairSystem.seconds_left(car, 100) <= 166, "đồng hồ vặn lùi không phải chờ thêm")

	car.repair_end_unix = 100 + 1201
	_check(RepairSystem.gem_cost(car, 100, _balance) == 3, "20 phút lẻ tốn 3 kim cương")
	data.gems = 2
	_check(RepairSystem.speed_up(data, "g1", 100, _balance) == RepairSystem.Result.NO_GEMS,
			"thiếu kim cương")
	data.gems = 3
	_check(RepairSystem.speed_up(data, "g1", 100, _balance) == RepairSystem.Result.OK
			and data.gems == 0 and car.body == 1.0, "tăng tốc")
	_check(RepairSystem.speed_up(data, "g1", 100, _balance)
			== RepairSystem.Result.NOT_REPAIRING, "không có gì để tăng tốc")

	data.money = 0
	_check(RepairSystem.start(data, "g1", price, "paint", 100, 2026, _balance)
			== RepairSystem.Result.NO_MONEY, "thiếu tiền sửa")


func _test_repair_all() -> void:
	var data := _garage_game()
	var car := _owned_car(data)
	var price := 350_000_000
	var total := RepairSystem.quote_all(car, price, 2026, _balance)
	var money := data.money
	data.money = total["cost"] - 1
	_check(RepairSystem.start_all(data, "g1", price, 1000, 2026, _balance)
			== RepairSystem.Result.NO_MONEY and car.repair_part.is_empty(), "thiếu tiền sửa tất cả")
	data.money = money
	_check(RepairSystem.start_all(data, "g1", price, 1000, 2026, _balance)
			== RepairSystem.Result.OK and data.money == money - total["cost"], "trả một lần")
	_check(car.repair_part == "engine" and car.repair_queue.size() == 4, "xếp hàng chờ")
	var loaded := SaveData.from_dict(JSON.parse_string(JSON.stringify(data.to_dict())), _balance)
	_check(RepairSystem.finish_due(loaded, 1000 + total["seconds"]).size() == 5,
			"lưu được hàng chờ, vắng lâu thì xong hết")
	var first := car.repair_end_unix
	_check(RepairSystem.finish_due(data, first).size() == 1 and car.repair_part == "body"
			and car.repair_start_unix == first, "xong việc này tới việc kế")
	_check(RepairSystem.finish_due(data, 1000 + total["seconds"]).size() == 4
			and car.repair_part.is_empty() and car.paint == 1.0, "sửa xong cả xe")


func _test_migrate_repair() -> void:
	var old := {"schema_version": 2, "cars": [{"uid": "a", "engine": 0.4}]}
	var data := SaveData.from_dict(old, _balance)
	_check(data.cars[0].as_bought().engine == 0.4, "nâng save bản 2")


func _showroom_car(data: SaveData, uid: String) -> CarInstance:
	var car := _car(0.8)
	car.uid = uid
	car.model_id = "vios"
	car.purchase_price = 200_000_000
	car.state = CarInstance.State.IN_GARAGE
	data.cars.append(car)
	return car


func _test_customers() -> void:
	var data := _garage_game()
	var car := _showroom_car(data, "s1")
	_showroom_car(data, "s2")
	_showroom_car(data, "s3")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	_check(CustomerSystem.list_car(data, "s1", 1000, _balance) == CustomerSystem.Result.OK,
			"đưa lên sàn")
	CustomerSystem.list_car(data, "s2", 1000, _balance)
	_check(CustomerSystem.list_car(data, "s3", 1000, _balance)
			== CustomerSystem.Result.NO_SLOT, "sàn đầy")
	var values := {"s1": 300_000_000, "s2": 300_000_000}
	_check(CustomerSystem.tick(data, values, 1059, _balance, rng).is_empty(), "chưa có khách")
	_check(CustomerSystem.tick(data, values, 1060, _balance, rng).size() == 2, "khách tới")
	_check(car.offer >= 246_000_000 and car.offer <= 336_000_000, "giá trả 82-112%")
	_check(CustomerSystem.reject(data, "s1", 1070, _balance) == CustomerSystem.Result.OK
			and car.offer == 0 and car.next_offer_unix == 1130, "từ chối chờ khách khác")
	CustomerSystem.tick(data, values, 10, _balance, rng)
	_check(car.next_offer_unix == 70, "đồng hồ vặn lùi không kẹt khách")
	data.garage_slots = 1
	_check(CustomerSystem.unlist(data, "s1") == CustomerSystem.Result.NO_SLOT, "gara đầy khi cất")
	data.garage_slots = 3
	_check(CustomerSystem.unlist(data, "s1") == CustomerSystem.Result.OK and car.offer == 0,
			"cất xe về gara")
	data.add_stat("sold", 1000)
	_check(CustomerSystem.interval(data, _balance) == 25, "khoảng chờ tối thiểu")


func _test_sell() -> void:
	var data := _garage_game()
	var car := _showroom_car(data, "s1")
	car.repair_spent = 10_000_000
	car.repair_part = "paint"
	_check(CustomerSystem.sell(data, "s1", 1) == CustomerSystem.Result.BUSY, "đang sửa không bán")
	car.repair_part = ""
	_check(CustomerSystem.sell(data, "s1", 250_000_000) == CustomerSystem.Result.OK, "bán xe")
	_check(data.cars.is_empty() and data.stat("sold") == 1, "xe rời salon")
	_check(data.stat("profit") == 40_000_000 and data.sold_models["vios"] == 1, "ghi lãi")
	_check(CustomerSystem.sale_xp(250_000_000, 40_000_000, _balance) == 90, "xp bán xe")
	_check(CustomerSystem.sale_xp(250_000_000, -1, _balance) == 50, "lỗ không trừ xp")
	_check(CustomerSystem.quick_price(200_000_000, _balance) == 110_000_000, "giá bán nhanh")
	var loaded := SaveData.from_dict(
			JSON.parse_string(JSON.stringify(data.to_dict())), _balance)
	_check(loaded.stat("sold") == 1 and int(loaded.sold_models["vios"]) == 1, "lưu số liệu")


func _test_slots() -> void:
	var data := _garage_game()
	data.money = 1_000_000_000
	var offer := ProgressionSystem.slot_offer(data, "garage", _balance)
	_check(offer["cost"] == 150_000_000 and offer["level"] == 2, "giá slot đầu")
	_check(ProgressionSystem.buy_slot(data, "garage", false, _balance)
			== ProgressionSystem.Result.NO_LEVEL, "chưa đủ cấp")
	data.level = 2
	_check(ProgressionSystem.buy_slot(data, "garage", false, _balance)
			== ProgressionSystem.Result.OK and data.garage_slots == 3
			and data.money == 850_000_000, "mua slot")
	_check(ProgressionSystem.slot_offer(data, "garage", _balance)["cost"] == 330_000_000,
			"giá tăng 2,2 lần")
	data.gems = 29
	_check(ProgressionSystem.buy_slot(data, "garage", true, _balance)
			== ProgressionSystem.Result.NO_GEMS, "thiếu kim cương mở slot")
	data.gems = 30
	_check(ProgressionSystem.buy_slot(data, "garage", true, _balance)
			== ProgressionSystem.Result.OK and data.gems == 0, "kim cương mở sớm")
	data.garage_slots = 6
	_check(ProgressionSystem.buy_slot(data, "garage", true, _balance)
			== ProgressionSystem.Result.MAXED, "hết slot")
	_check(ProgressionSystem.zone(1, _balance)["name"] == "ZONE_YARD"
			and ProgressionSystem.zone(12, _balance)["name"] == "ZONE_FLOORS", "khu theo cấp")
	_check(ProgressionSystem.models_unlocked_at(2, CarCatalog.load_models()).size() == 1,
			"xe mở ở cấp 2")


func _test_quests() -> void:
	var config := DataLoader.load_json("res://data/quests.json")
	var data := _garage_game()
	data.add_stat("sold", 5)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	_check(QuestSystem.refresh(data, 100, config, rng), "nhận nhiệm vụ mới")
	_check(not QuestSystem.refresh(data, 100, config, rng), "cùng ngày không đổi")
	var items := QuestSystem.list(data, config)
	_check(items.size() == 5 and QuestSystem.claimable_count(data, config) == 0,
			"3 ngày + 2 tuần, chưa xong cái nào")
	var quest: Dictionary = items[0]["quest"]
	_check(QuestSystem.claim(data, config, "daily", quest["id"]).is_empty(), "chưa đủ chưa nhận")
	data.add_stat(quest["stat"], int(quest["target"]))
	_check(not QuestSystem.claim(data, config, "daily", quest["id"]).is_empty(), "nhận thưởng")
	_check(QuestSystem.claim(data, config, "daily", quest["id"]).is_empty(), "không nhận hai lần")
	var loaded := SaveData.from_dict(
			JSON.parse_string(JSON.stringify(data.to_dict())), _balance)
	_check(not QuestSystem.refresh(loaded, 100, config, rng), "lưu được nhiệm vụ")
	var weekly: Array = data.quests["weekly"]["entries"].duplicate(true)
	QuestSystem.refresh(data, 101, config, rng)
	_check(data.quests["daily"]["period"] == 101 and data.quests["weekly"]["entries"] == weekly,
			"sang ngày chỉ đổi nhiệm vụ ngày")
	_check(QuestSystem.week_of(3) + 1 == QuestSystem.week_of(4), "tuần mới từ thứ Hai")


func _test_offline() -> void:
	_check(OfflineCalc.away_seconds(0, 10_000, _balance) == 0, "game mới")
	_check(OfflineCalc.away_seconds(1000, 1030, _balance) == 0, "vắng quá ngắn")
	_check(OfflineCalc.away_seconds(5000, 1000, _balance) == 0, "đồng hồ vặn lùi")
	_check(OfflineCalc.away_seconds(1000, 4600, _balance) == 3600, "một giờ")
	_check(OfflineCalc.away_seconds(1000, 1_000_000, _balance) == 28800, "tối đa 8 giờ")


func _test_first_sale_and_poor_offer() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var data := _garage_game()
	var car := _showroom_car(data, "f1")
	car.state = CarInstance.State.IN_SHOWROOM
	car.purchase_price = 200_000_000
	car.next_offer_unix = 0
	CustomerSystem.tick(data, {"f1": 100_000_000}, 1000, _balance, rng)
	_check(car.offer == 210_000_000, "khách đầu tiên trả có lãi")
	data.add_stat("sold")
	car.next_offer_unix = 0
	CustomerSystem.tick(data, {"f1": 100_000_000}, 2000, _balance, rng)
	_check(car.offer < car.capital(), "sau đó trả theo thị trường")
	car.offer = 190_000_000
	_check(CustomerSystem.is_poor_offer(car, 200_000_000, _balance), "giá lỗ, nên chờ")
	_check(not CustomerSystem.is_poor_offer(car, 150_000_000, _balance), "hết hy vọng có lãi")
	_check(GuideSystem.next_action(data, 0, 0, false, ["f1"]) == GuideSystem.Action.REJECT,
			"gợi ý từ chối")
	_check(GuideSystem.next_action(data, 0) == GuideSystem.Action.SELL, "giá ổn thì bán")


func _test_repair_then_list() -> void:
	var data := _garage_game()
	var car := _showroom_car(data, "a1")
	car.state = CarInstance.State.IN_GARAGE
	car.engine = 0.5
	var price := 350_000_000
	_check(RepairSystem.start_all(data, "a1", price, 1000, 2026, _balance)
			== RepairSystem.Result.OK, "bắt đầu sửa hết")
	car.auto_list = true
	var env := {"models": CarCatalog.load_models(), "balance": _balance,
			"staff": DataLoader.load_json("res://data/staff.json"), "year": 2026,
			"rng": RandomNumberGenerator.new()}
	car.model_id = "vios"
	AutomationSystem.step(data, 1001, env)
	_check(car.state == CarInstance.State.IN_GARAGE, "đang sửa thì chưa lên sàn")
	var slots := data.showroom_slots
	data.showroom_slots = 0
	AutomationSystem.step(data, 100_000, env)
	_check(car.state == CarInstance.State.IN_GARAGE and car.auto_list, "sàn đầy thì chờ")
	data.showroom_slots = slots
	AutomationSystem.step(data, 100_001, env)
	_check(car.state == CarInstance.State.IN_SHOWROOM and not car.auto_list, "sửa xong lên sàn")


func _test_guide() -> void:
	var data := _garage_game()
	_check(GuideSystem.tutorial_step(data) == 1
			and GuideSystem.next_action(data, 0) == GuideSystem.Action.BUY, "bước mua")
	var car := _showroom_car(data, "g")
	_check(GuideSystem.next_action(data, 0) == GuideSystem.Action.REPAIR, "bước sửa")
	data.add_stat("repairs")
	_check(GuideSystem.next_action(data, 0) == GuideSystem.Action.LIST, "bước trưng bày")
	CustomerSystem.list_car(data, "g", 0, _balance)
	_check(GuideSystem.next_action(data, 0) == GuideSystem.Action.WAIT, "chờ khách")
	car.offer = 1
	_check(GuideSystem.tutorial_step(data) == 4
			and GuideSystem.next_action(data, 0) == GuideSystem.Action.SELL, "bước bán")
	CustomerSystem.sell(data, "g", 1)
	_check(GuideSystem.tutorial_step(data) == 5
			and GuideSystem.next_action(data, 1) == GuideSystem.Action.CLAIM, "bước nhận thưởng")
	data.add_stat("claimed")
	_check(GuideSystem.tutorial_step(data) == 0
			and GuideSystem.next_action(data, 0) == GuideSystem.Action.BUY, "hết hướng dẫn")


func _test_staff() -> void:
	var config := DataLoader.load_json("res://data/staff.json")
	var data := _garage_game()
	data.money = 1_000_000_000
	_check(StaffSystem.hire(data, config, "mechanic") == StaffSystem.Result.NO_LEVEL,
			"chưa mở thợ máy")
	data.level = 5
	_check(StaffSystem.hire(data, config, "mechanic") == StaffSystem.Result.OK
			and data.money == 920_000_000, "thuê thợ máy")
	_check(StaffSystem.hire_cost(data, config, "mechanic") == 176_000_000, "giá nâng cấp")
	_check(is_equal_approx(StaffSystem.effect(data, config, "mechanic"), 0.3), "hiệu quả")
	var car := _car(0.5)
	_check(RepairSystem.quote(car, 350_000_000, "engine", 2026, _balance, 0.3)["seconds"] == 103,
			"thợ máy sửa nhanh hơn")
	_check(StaffSystem.auto_sell_ratio(data, config) == 0.0, "chưa có người bán")
	data.staff = {"washer": 2, "seller": 3.0}
	_check(is_equal_approx(StaffSystem.auto_sell_ratio(data, config), 1.03), "ngưỡng tự bán")
	_check(StaffSystem.offer_bonus(data, config).is_equal_approx(Vector2(0.04, 0.13)),
			"thưởng giá khách")
	var rng := RandomNumberGenerator.new()
	var in_range := true
	for i in 200:
		var offer := CustomerSystem.make_offer(1_000_000, _balance, rng, Vector2(0.04, 0.13))
		in_range = in_range and offer >= 860_000 and offer <= 1_250_000
	_check(in_range, "giá khách có thưởng")
	data.staff = {"mechanic": 5}
	_check(StaffSystem.hire(data, config, "mechanic") == StaffSystem.Result.MAXED, "tối đa")


func _test_automation() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var env := {"models": CarCatalog.load_models(), "balance": _balance,
			"staff": DataLoader.load_json("res://data/staff.json"), "year": 2026, "rng": rng}
	var now := 1_000_000

	var idle := _garage_game()
	AutomationSystem.step(idle, now, env)
	_check(idle.cars.is_empty(), "chưa thuê ai thì không tự mua")

	var data := _garage_game()
	data.money = 3_000_000_000
	data.staff = {"mechanic": 1, "seller": 1, "broker": 1}
	var helpers := SaveData.from_dict(data.to_dict(), _balance)
	AutomationSystem.step(helpers, now, env)
	_check(helpers.cars.is_empty(), "chưa có quản lý thì nhân viên không tự làm")
	data.manager = true
	var work := AutomationSystem.empty_report()
	AutomationSystem.step(data, now, env, work)
	_check(work["bought"].size() == 1, "môi giới tự mua")
	AutomationSystem.step(data, now + 10, env, work)
	_check(work["bought"].size() == 1, "môi giới chờ giữa hai lần mua")
	_check(work["started"] > 0, "thợ tự sửa")
	for time in range(now + 20, now + 7200, 10):
		AutomationSystem.step(data, time, env, work)
	_check(not work["sold"].is_empty(), "tự trưng bày và bán")
	_check(data.money >= 0, "không âm tiền")

	var restock := AutomationSystem.buy_cooldown(data, _balance, true)
	var stocked := _garage_game()
	stocked.money = 30_000_000_000
	stocked.manager = true
	stocked.garage_slots = 6
	stocked.showroom_slots = 4
	stocked.staff = {"broker": 1}
	for i in stocked.showroom_slots:
		AutomationSystem.step(stocked, now + i * restock, env)
	_check(stocked.cars.size() == stocked.showroom_slots, "thiếu xe thì mua bù liền")
	AutomationSystem.step(stocked, now + stocked.showroom_slots * restock, env)
	_check(stocked.cars.size() == stocked.showroom_slots, "đủ xe thì về nhịp thường")
	stocked.cars.pop_back()
	AutomationSystem.step(stocked, now + (stocked.showroom_slots + 1) * restock, env)
	AutomationSystem.step(stocked, now + (stocked.showroom_slots + 2) * restock, env)
	_check(stocked.cars.size() == stocked.showroom_slots, "bán bớt thì mua bù sau một nhịp ngắn")

	var away_env := env.duplicate()
	away_env["away"] = true
	var gone := _garage_game()
	gone.money = 30_000_000_000
	gone.manager = true
	gone.garage_slots = 6
	gone.showroom_slots = 4
	gone.staff = {"broker": 1}
	AutomationSystem.step(gone, now, away_env)
	AutomationSystem.step(gone, now + restock, away_env)
	_check(gone.cars.size() == 1, "vắng mặt không mua bù dồn dập")

	var poor := _garage_game()
	poor.money = 1000
	poor.manager = true
	poor.staff = {"broker": 1}
	AutomationSystem.step(poor, now, env)
	_check(poor.cars.is_empty() and poor.money == 1000, "không đủ tiền thì không mua")

	var off := _garage_game()
	off.staff = {"broker": 1}
	off.manager = true
	off.auto = {"broker": false}
	AutomationSystem.step(off, now, env)
	_check(off.cars.is_empty(), "tắt môi giới thì không mua")

	var held := _garage_game()
	held.staff = {"seller": 1}
	held.manager = true
	var car := _car(1.0)
	car.uid = "held"
	car.model_id = env["models"].keys()[0]
	car.state = CarInstance.State.IN_SHOWROOM
	held.cars.append(car)
	CustomerSystem.unlist(held, "held")
	AutomationSystem.step(held, now, env)
	_check(car.state == CarInstance.State.IN_GARAGE, "xe tự cất thì không bị đưa lên lại")
	_check(CarInstance.from_dict(car.to_dict()).hold, "giữ cờ cất xe khi lưu")

	var rich := _garage_game()
	rich.money = 3_000_000_000
	rich.staff = {"broker": 1}
	rich.manager = true
	rich.auto = {"budget": 0.0}
	var asked := AutomationSystem.step(rich, now, env)
	_check(asked["deal"] and rich.cars.is_empty(), "vượt mức chi thì hỏi, không tự mua")
	_check(AutomationSystem.pending_count(rich) == 1, "đếm việc chờ chốt")
	var kept := SaveData.from_dict(rich.to_dict(), _balance)
	_check(kept.deal != null and kept.deal.uid == rich.deal.uid, "lưu xe chờ chốt")
	var price := rich.deal.purchase_price
	_check(AutomationSystem.accept_deal(rich, _balance) == MarketSystem.Result.OK, "đồng ý mua")
	_check(rich.deal == null and rich.cars.size() == 1 and rich.money == 3_000_000_000 - price,
			"mua đúng giá")

	var ask_wait := int(_balance["auto"]["ask_wait_seconds"])
	var asking := 0
	var declined := 0
	for i in 40:
		var shop := _garage_game()
		shop.staff = {"seller": 1}
		shop.manager = true
		var shown := _car(1.0)
		shown.uid = "s%d" % i
		shown.model_id = env["models"].keys()[0]
		shown.state = CarInstance.State.IN_SHOWROOM
		shop.cars.append(shown)
		var visit := AutomationSystem.step(shop, now, env)
		if not visit["offers"].is_empty():
			asking += 1
			var offer := shown.offer
			AutomationSystem.step(shop, now + ask_wait - 1, env)
			_check(shown.offer == offer, "khách chờ chủ chốt")
		elif visit["sold"].is_empty():
			declined += 1
			_check(shown.offer == 0, "giá thấp bị từ chối")
	_check(asking > 0 and declined > 0, "có cả giá cần hỏi và giá bỏ qua")

	data.auto = {"budget": 0.25}
	var copy := SaveData.from_dict(data.to_dict(), _balance)
	_check(is_equal_approx(AutomationSystem.budget(copy, _balance), 0.25), "lưu mức chi")
	_check(is_equal_approx(AutomationSystem.next_budget(copy, _balance), 0.5), "đổi mức chi")


func _test_costs() -> void:
	var config := DataLoader.load_json("res://data/staff.json")
	var period := int(_balance["costs"]["period_seconds"])
	var now := 1_000_000
	var data := _garage_game()
	data.staff = {"mechanic": 2}
	data.manager = true
	var rent := CostSystem.rent_per_hour(data, _balance)
	_check(rent == 4 * int(_balance["costs"]["rent_per_slot_hour"]), "mặt bằng theo slot")
	_check(CostSystem.salaries_per_hour(data, config) == 8_000_000, "lương theo cấp")
	var cost := CostSystem.period_cost(data, _balance, config)
	var money := data.money
	_check(CostSystem.tick(data, now, _balance, config) == 0, "kỳ đầu chưa thu")
	CostSystem.tick(data, now + period, _balance, config)
	_check(data.money == money - cost, "thu một kỳ")
	_check(CostSystem.tick(data, now + period + 1, _balance, config) == 0, "không thu hai lần")
	_check(CostSystem.tick(data, now + period * 1000, _balance, config) == 0, "không truy thu")

	data.money = 1000
	data.next_cost_unix = now
	CostSystem.tick(data, now, _balance, config)
	_check(data.money == 0 and data.debt == cost - 1000, "thiếu tiền thì ghi nợ")
	_check(not AutomationSystem.active(data, "mechanic"), "nợ thì ngừng việc")
	_check(CostSystem.period_cost(data, _balance, config) < cost, "ngừng việc không tính lương")
	var copy := SaveData.from_dict(data.to_dict(), _balance)
	_check(copy.debt == data.debt and copy.next_cost_unix == data.next_cost_unix, "lưu khoản nợ")
	data.money = cost
	CostSystem.tick(data, now + 1, _balance, config)
	_check(data.debt == 0 and AutomationSystem.active(data, "mechanic"), "trả hết nợ thì làm lại")
	var ower := _garage_game()
	ower.debt = 5_000_000
	var work := AutomationSystem.step(ower, now, {"balance": _balance, "staff": config,
			"models": {}, "year": 2026, "rng": RandomNumberGenerator.new()})
	_check(work["repaid"] == 5_000_000 and work["costs"] == 0, "báo khoản vừa trả nợ")
	StaffSystem.dismiss(data, "mechanic")
	_check(CostSystem.salaries_per_hour(data, config) == 0, "cho nghỉ hết lương")

	var away := _garage_game()
	away.staff = {"mechanic": 2}
	var rent_only := roundi(CostSystem.rent_per_hour(away, _balance) * period / 3600.0)
	_check(CostSystem.period_cost(away, _balance, config, true) == rent_only,
			"vắng mặt chưa có quản lý chỉ tính mặt bằng")
	_check(CostSystem.period_cost(away, _balance, config) > rent_only, "đang chơi vẫn tính lương")
	away.next_cost_unix = now
	var report := AutomationSystem.step(away, now, {"balance": _balance, "staff": config,
			"models": {}, "year": 2026, "rng": RandomNumberGenerator.new(), "away": true})
	_check(report["costs"] == rent_only, "tính lúc vắng mặt bỏ lương")
	away.manager = true
	_check(CostSystem.period_cost(away, _balance, config, true)
			== CostSystem.period_cost(away, _balance, config), "có quản lý thì vắng vẫn trả lương")

	var street := SaveData.new_game(_balance)
	var open_cost := int(_balance["garage"]["open_cost"])
	street.money = open_cost
	_check(ProgressionSystem.garage_leaves_broke(street, _balance), "mở gara là hết vốn")
	street.money = ProgressionSystem.garage_ready_money(_balance)
	_check(not ProgressionSystem.garage_leaves_broke(street, _balance), "còn dư vốn")


func _test_achievements() -> void:
	var config := DataLoader.load_json("res://data/achievements.json")
	var models := CarCatalog.load_models()
	var data := _garage_game()
	_check(AchievementSystem.claimable_count(data, models, config) == 0, "chưa có thành tựu")
	data.add_stat("sold", 12)
	_check(AchievementSystem.claim(data, config, "sold")["target"] == 1, "nhận bậc 1")
	_check(AchievementSystem.claim(data, config, "sold")["target"] == 10, "nhận bậc 2")
	_check(AchievementSystem.claim(data, config, "sold").is_empty(), "bậc 3 chưa đủ")
	data.add_stat("profit", 20_000_000_000)
	for i in 3:
		AchievementSystem.claim(data, config, "profit")
	_check(AchievementSystem.claim(data, config, "profit").is_empty(), "hết bậc")
	_check(AchievementSystem.claim_collection(data, models, config, "Mazda").is_empty(),
			"chưa đủ bộ")
	data.sold_models = {"mazda3": 1, "cx5": 2}
	_check(AchievementSystem.claim_collection(data, models, config, "Mazda")["gems"] == 10,
			"đủ bộ Mazda")
	_check(AchievementSystem.claim_collection(data, models, config, "Mazda").is_empty(),
			"không nhận hai lần")


func _test_import() -> void:
	var models := CarCatalog.load_models()
	var data := _garage_game()
	data.money = 99
	var loaded := SaveData.parse_import(JSON.stringify(data.to_dict()), _balance, models)
	_check(loaded != null and loaded.money == 99, "nhập save")
	for bad: String in ["", "abc", "[1]", "{}", '{"schema_version": 999, "money": 1}',
			'{"schema_version": 4, "money": 1, "cars": [{"model_id": "x"}]}',
			'{"schema_version": 4, "money": 1, "stats": 5}']:
		_check(SaveData.parse_import(bad, _balance, models) == null, "từ chối: " + bad)
