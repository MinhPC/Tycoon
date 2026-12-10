class_name BusinessSystem
## Các chặng sau salon: quản lý, chi nhánh, đại lý xe mới và nhà máy.
## Xe mới và xe tự sản xuất đều là "dòng hàng": nhập theo lô, bán dần theo thời gian.
## Dòng hàng: {"kind": "new" | "own", "id", "count", "next_sale_unix"}.

enum Result { OK, OWNED, LOCKED, NO_MONEY, NO_LEVEL, FULL, NOT_FOUND }

## Thợ buôn, chủ gara, giám đốc, chủ chuỗi, chủ hãng, tập đoàn.
static func stage(data: SaveData) -> int:
	if data.won:
		return 6
	if data.factory:
		return 5
	if data.dealer or not data.branches.is_empty():
		return 4
	if data.manager:
		return 3
	return 2 if ProgressionSystem.has_garage(data) else 1


## Đủ điều kiện và đủ tiền cho một bước lên đời (quản lý, chi nhánh, đại lý, nhà máy).
static func can_advance(data: SaveData, balance: Dictionary) -> bool:
	# Thử trên bản sao nên không trừ tiền thật.
	var copy := SaveData.from_dict(data.to_dict(), balance)
	if hire_manager(copy, balance) == Result.OK or open_dealer(copy, balance) == Result.OK:
		return true
	if build_factory(copy, balance) == Result.OK:
		return true
	return balance["branches"].any(func(entry: Dictionary) -> bool:
		return data.manager and not entry["id"] in data.branches and data.money >= int(entry["cost"]))


static func staff_types(data: SaveData) -> int:
	return data.staff.keys().filter(func(id: String) -> bool:
		return StaffSystem.level(data, id) > 0).size()


static func hire_manager(data: SaveData, balance: Dictionary) -> Result:
	var cfg: Dictionary = balance["manager"]
	if data.manager:
		return Result.OWNED
	if not ProgressionSystem.has_garage(data) or staff_types(data) < int(cfg["staff_types"]):
		return Result.LOCKED
	if data.level < int(cfg["level"]):
		return Result.NO_LEVEL
	if not _pay(data, int(cfg["cost"])):
		return Result.NO_MONEY
	data.manager = true
	return Result.OK


static func branch(balance: Dictionary, id: String) -> Dictionary:
	for entry: Dictionary in balance["branches"]:
		if entry["id"] == id:
			return entry
	return {}


static func branch_income_per_hour(data: SaveData, balance: Dictionary) -> int:
	var total := 0
	for id: String in data.branches:
		total += int(branch(balance, id).get("per_hour", 0))
	return total


static func open_branch(data: SaveData, id: String, now: int, balance: Dictionary) -> Result:
	var entry := branch(balance, id)
	if entry.is_empty():
		return Result.NOT_FOUND
	if id in data.branches:
		return Result.OWNED
	if not data.manager:
		return Result.LOCKED
	if not _pay(data, int(entry["cost"])):
		return Result.NO_MONEY
	if data.branches.is_empty():
		data.branch_unix = now
	data.branches.append(id)
	return Result.OK


static func open_dealer(data: SaveData, balance: Dictionary) -> Result:
	if data.dealer:
		return Result.OWNED
	if not data.manager:
		return Result.LOCKED
	if not _pay(data, int(balance["dealer"]["cost"])):
		return Result.NO_MONEY
	data.dealer = true
	return Result.OK


static func build_factory(data: SaveData, balance: Dictionary) -> Result:
	var cfg: Dictionary = balance["factory"]
	if data.factory:
		return Result.OWNED
	if not data.dealer or data.branches.size() < int(cfg["branches_needed"]):
		return Result.LOCKED
	if not _pay(data, int(cfg["cost"])):
		return Result.NO_MONEY
	data.factory = true
	return Result.OK


## `spec`: {"name", "body", "engine", "trim", "tier"}.
static func add_design(data: SaveData, spec: Dictionary, balance: Dictionary) -> Result:
	var cfg: Dictionary = balance["factory"]
	if not data.factory:
		return Result.LOCKED
	if data.designs.size() >= int(cfg["max_designs"]):
		return Result.FULL
	if not (cfg["bodies"].has(spec.get("body")) and cfg["engines"].has(spec.get("engine"))
			and cfg["trims"].has(spec.get("trim")) and cfg["tiers"].has(spec.get("tier"))):
		return Result.NOT_FOUND
	if not _pay(data, int(cfg["design_cost"])):
		return Result.NO_MONEY
	var design := spec.duplicate()
	design["id"] = "d%d" % (data.designs.size() + 1)
	data.designs.append(design)
	return Result.OK


static func design(data: SaveData, id: String) -> Dictionary:
	for entry: Dictionary in data.designs:
		if entry["id"] == id:
			return entry
	return {}


## Kiểu xe đang được chuộng hôm nay, bán nhanh gấp đôi.
static func trend(day: int, balance: Dictionary) -> String:
	var bodies: Array = balance["factory"]["bodies"].keys()
	return bodies[posmod(day, bodies.size())]


static func unit_cost(data: SaveData, kind: String, id: String, balance: Dictionary,
		models: Dictionary) -> int:
	if kind == "new":
		return roundi(models[id].base_price * float(balance["dealer"]["wholesale"]))
	var spec := design(data, id)
	var cfg: Dictionary = balance["factory"]
	return (int(cfg["bodies"][spec["body"]]) + int(cfg["engines"][spec["engine"]])
			+ int(cfg["trims"][spec["trim"]]))


static func unit_price(data: SaveData, kind: String, id: String, balance: Dictionary,
		models: Dictionary) -> int:
	if kind == "new":
		return roundi(models[id].base_price * float(balance["dealer"]["retail"]))
	var tier: Dictionary = balance["factory"]["tiers"][design(data, id)["tier"]]
	return roundi(unit_cost(data, kind, id, balance, models) * float(tier["markup"]))


## Giây giữa hai chiếc bán được: chi nhánh chuộng kiểu xe và xu hướng làm bán nhanh hơn.
static func sale_seconds(data: SaveData, kind: String, id: String, day: int, balance: Dictionary,
		models: Dictionary) -> int:
	var body: String
	var base: float
	var speed := 1.0
	if kind == "new":
		body = models[id].body_type
		base = float(balance["dealer"]["sale_seconds"])
	else:
		var spec := design(data, id)
		body = spec["body"]
		base = float(balance["factory"]["tiers"][spec["tier"]]["sale_seconds"])
		if body == trend(day, balance):
			speed += float(balance["factory"]["trend_bonus"])
	for owned: String in data.branches:
		if body in branch(balance, owned).get("bodies", []):
			speed += float(balance["branch_speed_bonus"])
	return maxi(1, roundi(base / speed))


static func line(data: SaveData, kind: String, id: String) -> Dictionary:
	for entry: Dictionary in data.lines:
		if entry["kind"] == kind and entry["id"] == id:
			return entry
	return {}


## Dòng xe mới đang còn hàng; đại lý chỉ bày được vài dòng cùng lúc.
static func dealer_lines(data: SaveData) -> int:
	return data.lines.filter(func(entry: Dictionary) -> bool:
		return entry["kind"] == "new" and int(entry["count"]) > 0).size()


## Nhập (hoặc sản xuất) một lô, trả tiền trước.
static func restock(data: SaveData, kind: String, id: String, now: int, day: int,
		balance: Dictionary, models: Dictionary) -> Result:
	if kind == "new":
		if not data.dealer:
			return Result.LOCKED
		if not models.has(id):
			return Result.NOT_FOUND
		if models[id].unlock_level > data.level:
			return Result.NO_LEVEL
	elif design(data, id).is_empty():
		return Result.NOT_FOUND
	var cfg: Dictionary = balance["dealer" if kind == "new" else "factory"]
	var entry := line(data, kind, id)
	var count := 0 if entry.is_empty() else int(entry["count"])
	var batch := int(cfg["batch"])
	if count + batch > int(cfg["max_stock"]):
		return Result.FULL
	if kind == "new" and count == 0 and dealer_lines(data) >= int(cfg["max_lines"]):
		return Result.FULL
	if not _pay(data, unit_cost(data, kind, id, balance, models) * batch):
		return Result.NO_MONEY
	if entry.is_empty():
		entry = {"kind": kind, "id": id, "count": 0, "next_sale_unix": 0}
		data.lines.append(entry)
	if count == 0:
		entry["next_sale_unix"] = now + sale_seconds(data, kind, id, day, balance, models)
	entry["count"] = count + batch
	return Result.OK


## Thu tiền chi nhánh và bán hàng tồn tới thời điểm `now`, tối đa bằng thời gian vắng mặt cho phép.
## Trả về {"income", "sold", "own_sold"}.
static func tick(data: SaveData, now: int, day: int, balance: Dictionary,
		models: Dictionary) -> Dictionary:
	var longest := int(balance["offline"]["max_seconds"])
	var income := 0
	var sold := 0
	var own := 0
	if not data.branches.is_empty():
		var seconds := clampi(now - data.branch_unix, 0, longest)
		@warning_ignore("integer_division")
		var earned := branch_income_per_hour(data, balance) * seconds / 3600
		income += earned
		data.add_stat("profit", earned)
		data.branch_unix = now
	for entry: Dictionary in data.lines:
		var count := int(entry["count"])
		if count <= 0:
			continue
		var wait := sale_seconds(data, entry["kind"], entry["id"], day, balance, models)
		# Đồng hồ máy bị vặn lùi thì không bắt chờ quá một lượt.
		var next := clampi(int(entry["next_sale_unix"]), now - longest, now + wait)
		if now >= next:
			@warning_ignore("integer_division")
			var done := mini(count, (now - next) / wait + 1)
			var price := unit_price(data, entry["kind"], entry["id"], balance, models)
			income += done * price
			data.add_stat("profit",
					done * (price - unit_cost(data, entry["kind"], entry["id"], balance, models)))
			sold += done
			if entry["kind"] == "own":
				own += done
			entry["count"] = count - done
			next += done * wait
		entry["next_sale_unix"] = next
	data.money += income
	if own > 0:
		data.add_stat("own_sold", own)
	return {"income": income, "sold": sold, "own_sold": own}


## Đủ số xe tự sản xuất đã bán thì thành tập đoàn. Chỉ báo một lần.
static func check_goal(data: SaveData, balance: Dictionary) -> bool:
	if data.won or data.stat("own_sold") < int(balance["factory"]["goal"]):
		return false
	data.won = true
	return true


## Quản lý đề xuất nâng cấp rẻ nhất đang thừa sức mua.
## {} hoặc {"type": "staff" | "slot", "id", "cost"}.
static func upgrade_proposal(data: SaveData, now: int, balance: Dictionary,
		staff: Dictionary) -> Dictionary:
	var cfg: Dictionary = balance["manager"]
	if not data.manager or (now < data.upgrade_snooze_unix
			and data.upgrade_snooze_unix <= now + int(cfg["snooze_seconds"])):
		return {}
	var limit := data.money / float(cfg["upgrade_money_ratio"])
	var best := {}
	for entry: Dictionary in staff["staff"]:
		var id: String = entry["id"]
		if StaffSystem.level(data, id) >= int(entry["max"]) or data.level < int(entry["unlock_level"]):
			continue
		var cost := StaffSystem.hire_cost(data, staff, id)
		if cost <= limit and (best.is_empty() or cost < best["cost"]):
			best = {"type": "staff", "id": id, "cost": cost}
	for kind: String in ["garage", "showroom"]:
		var offer := ProgressionSystem.slot_offer(data, kind, balance)
		if offer["maxed"] or data.level < offer["level"]:
			continue
		if offer["cost"] <= limit and (best.is_empty() or offer["cost"] < best["cost"]):
			best = {"type": "slot", "id": kind, "cost": offer["cost"]}
	return best


static func _pay(data: SaveData, cost: int) -> bool:
	if data.money < cost:
		return false
	data.money -= cost
	return true
