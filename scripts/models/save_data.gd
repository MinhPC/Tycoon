class_name SaveData
## Toàn bộ tiến trình của người chơi.

const SCHEMA_VERSION := 7

var money: int = 0
## Tiền mặt bằng và lương chưa trả được.
var debt: int = 0
var next_cost_unix: int = 0
var gems: int = 0
var level: int = 1
var xp: int = 0
var cars: Array[CarInstance] = []
## Xe đang rao ở chợ, lưu lại để thoát game không đổi được xe.
var market: Array[CarInstance] = []
var market_refresh_unix: int = 0
var garage_slots: int = 0
var showroom_slots: int = 0
var staff: Dictionary = {}
## Lựa chọn tự động: id nhân viên -> bật/tắt, "budget" -> phần tiền môi giới được chi.
var auto: Dictionary = {}
var next_auto_buy_unix: int = 0
## Xe môi giới xin mua vì vượt mức chi, chờ người chơi chốt.
var deal: CarInstance = null
var quests: Dictionary = {}
## Số liệu cộng dồn: sold, repairs, bought, profit.
var stats: Dictionary = {}
## Mẫu xe đã từng bán: model_id -> số lần.
var sold_models: Dictionary = {}
## id -> số bậc đã nhận thưởng.
var achievements: Dictionary = {}
var last_exit_unix: int = 0
var sound_on: bool = true
var vibration_on: bool = true


func stat(key: String) -> int:
	return int(stats.get(key, 0))


func add_stat(key: String, amount: int = 1) -> void:
	stats[key] = stat(key) + amount


static func new_game(balance: Dictionary) -> SaveData:
	var start: Dictionary = balance["start"]
	var data := SaveData.new()
	data.money = int(start["money"])
	data.gems = int(start["gems"])
	data.garage_slots = int(start["garage_slots"])
	data.showroom_slots = int(start["showroom_slots"])
	return data


func to_dict() -> Dictionary:
	return {
		"schema_version": SCHEMA_VERSION,
		"money": money, "debt": debt, "next_cost_unix": next_cost_unix, "gems": gems, "level": level, "xp": xp,
		"cars": cars.map(func(c: CarInstance) -> Dictionary: return c.to_dict()),
		"market": market.map(func(c: CarInstance) -> Dictionary: return c.to_dict()),
		"market_refresh_unix": market_refresh_unix,
		"garage_slots": garage_slots, "showroom_slots": showroom_slots,
		"staff": staff, "quests": quests, "stats": stats, "sold_models": sold_models,
		"achievements": achievements, "last_exit_unix": last_exit_unix,
		"auto": auto, "next_auto_buy_unix": next_auto_buy_unix,
		"deal": {} if deal == null else deal.to_dict(),
		"sound_on": sound_on, "vibration_on": vibration_on,
	}


## Trường thiếu sẽ lấy giá trị của game mới.
static func from_dict(raw: Dictionary, balance: Dictionary) -> SaveData:
	var d := migrate(raw)
	var data := new_game(balance)
	data.money = int(d.get("money", data.money))
	data.gems = int(d.get("gems", data.gems))
	data.debt = int(d.get("debt", 0))
	data.next_cost_unix = int(d.get("next_cost_unix", 0))
	data.level = int(d.get("level", data.level))
	data.xp = int(d.get("xp", data.xp))
	for car_dict: Dictionary in d.get("cars", []):
		data.cars.append(CarInstance.from_dict(car_dict))
	for car_dict: Dictionary in d.get("market", []):
		data.market.append(CarInstance.from_dict(car_dict))
	data.market_refresh_unix = int(d.get("market_refresh_unix", 0))
	data.garage_slots = int(d.get("garage_slots", data.garage_slots))
	data.showroom_slots = int(d.get("showroom_slots", data.showroom_slots))
	data.staff = d.get("staff", {})
	data.quests = d.get("quests", {})
	data.stats = d.get("stats", {})
	data.sold_models = d.get("sold_models", {})
	data.achievements = d.get("achievements", {})
	data.last_exit_unix = int(d.get("last_exit_unix", 0))
	data.sound_on = bool(d.get("sound_on", true))
	data.vibration_on = bool(d.get("vibration_on", true))
	data.auto = d.get("auto", {})
	data.next_auto_buy_unix = int(d.get("next_auto_buy_unix", 0))
	var offered: Dictionary = d.get("deal", {})
	if not offered.is_empty():
		data.deal = CarInstance.from_dict(offered)
	return data


## Đọc save dán từ ngoài vào; trả null nếu không hợp lệ.
static func parse_import(text: String, balance: Dictionary, models: Dictionary) -> SaveData:
	var json := JSON.new()
	if json.parse(text) != OK or not json.data is Dictionary:
		return null
	var d: Dictionary = json.data
	if not d.get("schema_version") is float or not d.get("money") is float:
		return null
	if int(d["schema_version"]) > SCHEMA_VERSION:
		return null
	for key: String in ["cars", "market"]:
		if not d.get(key, []) is Array:
			return null
		for car: Variant in d.get(key, []):
			if not car is Dictionary or not models.has(car.get("model_id")):
				return null
	for key: String in ["staff", "quests", "stats", "sold_models", "achievements", "auto", "deal"]:
		if not d.get(key, {}) is Dictionary:
			return null
	var offered: Dictionary = d.get("deal", {})
	if not offered.is_empty() and not models.has(offered.get("model_id")):
		return null
	return from_dict(d, balance)


## Nâng save cũ lên cấu trúc hiện tại, mỗi bước một phiên bản.
static func migrate(raw: Dictionary) -> Dictionary:
	var d := raw.duplicate(true)
	var version := int(d.get("schema_version", 0))
	while version < SCHEMA_VERSION:
		match version:
			0:
				pass # Bản 0 chưa ghi schema_version, các trường giữ nguyên.
			1:
				# Bản 2 thêm Chợ xe.
				d["market"] = []
				d["market_refresh_unix"] = 0
			2:
				# Bản 3 thêm sửa xe: xe đã mua lấy chỉ số hiện tại làm mốc "trước".
				for car: Dictionary in d.get("cars", []):
					var parts := {}
					for part: String in ["engine", "body", "interior", "tires", "paint"]:
						parts[part] = car.get(part, 1.0)
					car["bought_parts"] = parts
			3:
				# Bản 4 thêm bán xe: các trường mới lấy mặc định.
				pass
			4:
				# Bản 5 thêm nhân viên tự làm việc: các trường mới lấy mặc định.
				pass
			5:
				# Bản 6 thêm xe chờ chốt mua: mặc định không có.
				pass
			6:
				# Bản 7 thêm chi phí vận hành: chưa nợ, kỳ đầu tính từ lúc chơi lại.
				pass
		version += 1
	d["schema_version"] = version
	return d
