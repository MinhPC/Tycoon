extends Node
## Chạy thử giao diện: mua → sửa → trưng bày → bán, mở các màn và chụp ảnh.
## godot res://tests/smoke.tscn -- --save-path=user://smoke.json [--shots=<thư mục>]
## Bỏ --shots để chạy được với --headless.

var _shots := ""
var _salon: Node


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots = arg.trim_prefix("--shots=")
	if SaveManager.save_path == SaveManager.DEFAULT_SAVE_PATH:
		push_error("Smoke test cần --save-path để không đè save thật.")
		get_tree().quit(1)
		return
	SaveManager.delete_save()
	await _run()
	SaveStore.delete(SaveManager.save_path)
	print("Smoke test xong")
	get_tree().quit()


func _run() -> void:
	_salon = load("res://scenes/main_salon.tscn").instantiate()
	add_child(_salon)
	await _shot("01_salon_moi")

	Economy.refresh_market()
	await _popup("market", "02_cho_xe")
	var listings := GameState.data.market.duplicate()
	listings.sort_custom(func(a: CarInstance, b: CarInstance) -> bool:
		return a.purchase_price < b.purchase_price)
	await _street(listings[0])
	GameState.data.money = 3_000_000_000
	_expect(Economy.open_garage() == ProgressionSystem.Result.OK, "mở gara")
	await _shot("02f_salon_co_gara")
	Economy.refresh_market()
	listings = GameState.data.market.duplicate()
	listings.sort_custom(func(a: CarInstance, b: CarInstance) -> bool:
		return a.purchase_price < b.purchase_price)
	Economy.buy_car(listings[0].uid)
	Economy.buy_car(listings[1].uid)
	var first: CarInstance = GameState.data.cars[0]
	Economy.start_repair(first.uid, "engine")
	await _popup("garage", "03_gara")
	await _shot("03b_salon_tho_sua", 4.0)
	Economy.speed_up_repair(first.uid)
	var second: CarInstance = GameState.data.cars[1]
	await _popup("garage", "03c_sua_tat_ca")
	_expect(Economy.start_repair_all(second.uid) == RepairSystem.Result.OK, "sửa tất cả")
	await _popup("garage", "03d_hang_cho")
	Economy.list_car(first.uid)
	first.next_offer_unix = 0
	Economy.run_staff()
	await _shot("03e_gara_ra_san", 0.6)
	await _popup("showroom", "04_san_xe")
	await _popup("car_detail", "05_chi_tiet",
			func(popup: Control) -> void: popup.uid = first.uid)
	UIManager.toast("Thử thông báo nổi có nền, chữ dài để xem xuống dòng ra sao")
	await _shot("05b_thong_bao", 0.3)
	await _shot("06_salon_co_khach")
	Economy.sell_to_customer(first.uid)
	await _shot("07_ban_xe", 0.5)
	await _shot("07b_sau_ban", 2.0)
	UIManager.close_top()
	await _popup("shop", "08_cua_hang")
	await _popup("settings", "09_cai_dat")
	var exported := SaveManager.export_text()
	_expect(SaveManager.import_text(exported), "xuất rồi nhập lại save")
	await _popup("slot_shop", "10_mo_slot")
	Economy.add_xp(Economy.xp_to_next())
	await _shot("11_len_cap")
	UIManager.close_top()
	await _shot("12_salon_cap_2")
	GameState.data.add_stat("sold", 30)
	await _popup("quests", "13_nhiem_vu")
	SaveManager.away_since = Economy.now_unix() - 7200
	# Nhiệm vụ đổi ngày sẽ lưu game, không được làm mất phần offline.
	GameState.data.quests = {}
	Economy.refresh_quests()
	EventBus.app_resumed.emit()
	await _shot("14_offline")
	UIManager.close_top()

	GameState.data.level = 5
	await _popup("staff", "15_nhan_vien")
	Economy.hire_staff("seller")
	Economy.hire_staff("broker")
	Economy.hire_staff("mechanic")
	GameState.data.manager = true
	await _popup("staff", "15b_nhan_vien_tu_dong")
	Economy.refresh_market()
	Economy.buy_car(GameState.data.market[0].uid)
	var last: CarInstance = GameState.data.cars.back()
	Economy.list_car(last.uid)
	SaveManager.away_since = Economy.now_unix() - 7200
	EventBus.app_resumed.emit()
	await _shot("16_offline_co_ban")
	UIManager.close_top()
	GameState.data.auto["budget"] = 0.0
	GameState.data.next_auto_buy_unix = 0
	GameState.data.money = 5_000_000_000
	GameState.data.garage_slots = 4
	Economy.run_staff()
	_expect(GameState.data.deal != null, "môi giới không hỏi xe vượt mức chi")
	await _shot("17_salon_cho_chot")
	await _popup("inbox", "18_cho_chot")
	_expect(Economy.accept_deal() == MarketSystem.Result.OK, "đồng ý mua xe chờ chốt")
	await _broke()
	await _empire()


## Quản lý, chi nhánh, đại lý, nhà máy và màn thắng.
func _empire() -> void:
	var data := GameState.data
	var ok := BusinessSystem.Result.OK
	data.loan = 0
	data.level = 12
	data.money = 900_000_000_000
	data.staff = {"mechanic": 1, "seller": 1, "broker": 1}
	data.manager = false
	await _popup("journey", "21_lo_trinh")
	_expect(Economy.hire_manager() == ok, "thuê quản lý")
	await _popup("inbox", "22_de_xuat")
	for id: String in ["downtown", "suburb"]:
		_expect(Economy.open_branch(id) == ok, "mở chi nhánh " + id)
	_expect(Economy.open_dealer() == ok, "mở đại lý")
	_expect(Economy.restock("new", "vios") == ok, "nhập xe mới")
	_expect(Economy.build_factory() == ok, "xây nhà máy")
	await _popup("business", "23_thiet_ke")
	_expect(Economy.add_design({"name": "VX-1", "body": "suv", "engine": "electric",
			"trim": "premium", "tier": "mid"}) == ok, "thiết kế xe")
	_expect(Economy.restock("own", "d1") == ok, "sản xuất")
	await _popup("business", "24_nha_may")
	await _popup("journey", "25_lo_trinh_cuoi")
	data.stats["own_sold"] = 500
	Economy.run_business()
	await _shot("26_tap_doan")
	_expect(data.won, "chưa thành tập đoàn")
	UIManager.close_top()
	await _popup("shop", "27_cua_hang_cho")


## Hết xe, hết tiền thì được vay.
func _broke() -> void:
	GameState.data.cars.clear()
	GameState.data.deal = null
	GameState.data.staff = {}
	GameState.data.money = 0
	EventBus.cars_changed.emit()
	await _shot("19_het_von")
	_expect(Economy.borrow() and GameState.data.money > 0, "vay ngân hàng")
	await _popup("staff", "20_no_ngan_hang")


## Chặng đầu chưa có gara: mua là rao bán luôn.
func _street(listing: CarInstance) -> void:
	_expect(Economy.buy_car(listing.uid) == MarketSystem.Result.OK, "mua xe bán dạo")
	var car: CarInstance = GameState.data.cars[0]
	_expect(car.state == CarInstance.State.IN_SHOWROOM, "xe không ra bãi bán")
	car.next_offer_unix = 0
	Economy.run_staff()
	await _shot("02a_xe_chay_vao", 0.7)
	await _shot("02b_ban_dao", 2.0)
	await _popup("car_detail", "02c_chi_tiet_dao",
			func(popup: Control) -> void: popup.uid = car.uid)
	await _popup("staff", "02d_chua_co_gara")
	await _popup("slot_shop", "02e_mo_gara", func(popup: Control) -> void: popup.kind = "garage")
	Economy.sell_to_customer(car.uid)


func _expect(ok: bool, name: String) -> void:
	if not ok:
		push_error("Smoke: " + name)


func _popup(scene: String, shot: String, setup: Callable = Callable()) -> void:
	UIManager.open(load("res://scenes/%s.tscn" % scene), setup)
	await _shot(shot)
	UIManager.close_top()
	await get_tree().create_timer(0.2).timeout


func _shot(file: String, wait: float = 0.5) -> void:
	await get_tree().create_timer(wait).timeout
	if _shots.is_empty():
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_shots.path_join(file + ".png"))
