extends SceneTree
## Test logic thuần. Chạy: godot --headless -s tests/run_tests.gd

const SAVE_PATH := "user://test_save.json"

var _failures := 0
var _checks := 0
var _balance: Dictionary


func _init() -> void:
	_balance = DataLoader.load_json("res://data/balance.json")
	_test_condition_and_market()
	_test_repair_is_profitable()
	_test_money_format()
	_test_xp()
	_test_save_round_trip()
	_test_save_recovery()
	_test_migrate()
	_test_font_vietnamese()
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


func _test_save_round_trip() -> void:
	SaveStore.delete(SAVE_PATH)
	_check(_read()["status"] == SaveStore.Status.MISSING, "chưa có save")
	var data := SaveData.new_game(_balance)
	data.money = 12_345_678_901
	var car := _car(0.5, 2018, 70_000)
	car.uid = "xe1"
	car.mods.append("mâm")
	data.cars.append(car)
	_check(SaveStore.write(SAVE_PATH, data.to_dict()) == OK, "ghi save")
	var loaded := SaveData.from_dict(_read()["data"], _balance)
	_check(loaded.money == 12_345_678_901, "giữ số tiền lớn")
	_check(loaded.cars.size() == 1 and loaded.cars[0].to_dict() == car.to_dict(), "giữ xe")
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
