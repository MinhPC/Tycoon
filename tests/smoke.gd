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
	GameState.data.money = 3_000_000_000
	Economy.buy_car(listings[0].uid)
	Economy.buy_car(listings[1].uid)
	var first: CarInstance = GameState.data.cars[0]
	Economy.start_repair(first.uid, "engine")
	await _popup("garage", "03_gara")
	await _shot("03b_salon_tho_sua", 4.0)
	Economy.speed_up_repair(first.uid)
	Economy.list_car(first.uid)
	first.next_offer_unix = 0
	Economy.run_staff()
	await _popup("showroom", "04_san_xe")
	await _popup("car_detail", "05_chi_tiet",
			func(popup: Control) -> void: popup.uid = first.uid)
	await _shot("06_salon_co_khach")
	Economy.sell_to_customer(first.uid)
	await _shot("07_ban_xe", 0.5)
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
	var money := GameState.data.money
	EventBus.app_resumed.emit()
	_expect(GameState.data.money > money, "mất thu nhập offline khi sang ngày")
	await _shot("14_offline")
	UIManager.close_top()

	GameState.data.level = 5
	await _popup("staff", "15_nhan_vien")
	Economy.hire_staff("seller")
	Economy.hire_staff("broker")
	Economy.hire_staff("mechanic")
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
