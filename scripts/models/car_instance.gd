class_name CarInstance
## Một chiếc xe cụ thể, được lưu vào save.

enum State { IN_MARKET, IN_GARAGE, IN_SHOWROOM, SOLD }

var uid: String = ""
var model_id: String = ""
var year: int = 2020
var km: int = 0
var engine: float = 1.0
var body: float = 1.0
var interior: float = 1.0
var tires: float = 1.0
var paint: float = 1.0
var mods: Array[String] = []
var purchase_price: int = 0
var repair_spent: int = 0
var state: int = State.IN_MARKET
var hidden_defect: String = ""
var defect_revealed: bool = false
var inspected: bool = false
var color_index: int = 0
## Chỉ số lúc mới mua, để so sánh trước/sau.
var bought_parts: Dictionary = {}
## Hạng mục đang sửa, rỗng nếu không sửa.
var repair_part: String = ""
var repair_start_unix: int = 0
var repair_end_unix: int = 0
## Hạng mục chờ sửa tiếp, đã trả tiền: [{"part", "seconds"}].
var repair_queue: Array = []
## Giá khách đang trả khi xe trên sàn, 0 là chưa có khách.
var offer: int = 0
var next_offer_unix: int = 0
## Đã xem cảnh rửa và đánh bóng khi vào gara (chỉ là hình ảnh).
var wash_shown: bool = false
## Người chơi tự cất về gara: nhân viên không tự đưa lên sàn lại.
var hold: bool = false
## Sửa xong hết thì tự đưa lên sàn (nút "Sửa hết & lên sàn").
var auto_list: bool = false


func to_dict() -> Dictionary:
	return {
		"uid": uid, "model_id": model_id, "year": year, "km": km,
		"engine": engine, "body": body, "interior": interior, "tires": tires, "paint": paint,
		"mods": mods.duplicate(), "purchase_price": purchase_price, "repair_spent": repair_spent,
		"state": state, "hidden_defect": hidden_defect, "defect_revealed": defect_revealed,
		"inspected": inspected, "color_index": color_index,
		"bought_parts": bought_parts.duplicate(), "repair_part": repair_part,
		"repair_start_unix": repair_start_unix, "repair_end_unix": repair_end_unix,
		"repair_queue": repair_queue.duplicate(true),
		"offer": offer, "next_offer_unix": next_offer_unix, "wash_shown": wash_shown,
		"hold": hold, "auto_list": auto_list,
	}


static func from_dict(d: Dictionary) -> CarInstance:
	var car := CarInstance.new()
	car.uid = str(d.get("uid", ""))
	car.model_id = str(d.get("model_id", ""))
	car.year = int(d.get("year", 2020))
	car.km = int(d.get("km", 0))
	car.engine = float(d.get("engine", 1.0))
	car.body = float(d.get("body", 1.0))
	car.interior = float(d.get("interior", 1.0))
	car.tires = float(d.get("tires", 1.0))
	car.paint = float(d.get("paint", 1.0))
	car.mods.assign(d.get("mods", []))
	car.purchase_price = int(d.get("purchase_price", 0))
	car.repair_spent = int(d.get("repair_spent", 0))
	car.state = int(d.get("state", State.IN_MARKET))
	car.hidden_defect = str(d.get("hidden_defect", ""))
	car.defect_revealed = bool(d.get("defect_revealed", false))
	car.inspected = bool(d.get("inspected", false))
	car.color_index = int(d.get("color_index", 0))
	car.bought_parts = d.get("bought_parts", {}).duplicate()
	car.repair_part = str(d.get("repair_part", ""))
	car.repair_start_unix = int(d.get("repair_start_unix", 0))
	car.repair_end_unix = int(d.get("repair_end_unix", 0))
	car.repair_queue = d.get("repair_queue", []).duplicate(true)
	car.offer = int(d.get("offer", 0))
	car.next_offer_unix = int(d.get("next_offer_unix", 0))
	# Save cũ chưa có khoá này: xe được rửa ở lần mở gara kế tiếp.
	car.wash_shown = bool(d.get("wash_shown", false))
	car.hold = bool(d.get("hold", false))
	car.auto_list = bool(d.get("auto_list", false))
	return car


func is_queued(part: String) -> bool:
	return repair_queue.any(func(job: Dictionary) -> bool: return job["part"] == part)


func capital() -> int:
	return purchase_price + repair_spent


func snapshot_parts() -> Dictionary:
	return {"engine": engine, "body": body, "interior": interior, "tires": tires, "paint": paint}


## Bản sao mang chỉ số lúc mới mua.
func as_bought() -> CarInstance:
	var copy := CarInstance.from_dict(to_dict())
	for part: String in bought_parts:
		copy.set(part, float(bought_parts[part]))
	return copy
