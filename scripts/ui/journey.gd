extends GamePopup
## Hành trình từ thợ buôn tới tập đoàn: đang ở chặng nào, mở chặng tiếp theo.

const SLOT_SCENE := preload("res://scenes/slot_shop.tscn")
const BUSINESS_SCENE := preload("res://scenes/business.tscn")

var _list: VBoxContainer


func _ready() -> void:
	add_title(tr("JOURNEY_TITLE"))
	content.custom_minimum_size = Vector2(980, 0)
	_list = UIKit.scroll_list(body, get_viewport_rect().size.y, 0.58)
	if GameState.data.dealer:
		add_button(tr("JOURNEY_BUSINESS"), func() -> void: UIManager.open(BUSINESS_SCENE))
	add_button(tr("COMMON_CLOSE"), UIManager.close_top)
	EventBus.business_changed.connect(_rebuild, CONNECT_DEFERRED)
	EventBus.cars_changed.connect(_rebuild, CONNECT_DEFERRED)
	_rebuild()


func _rebuild() -> void:
	UIKit.clear(_list)
	var data := GameState.data
	var stage := BusinessSystem.stage(data)
	if data.won:
		_add_victory()
	_add_garage(stage)
	_add_manager(stage)
	_add_expansion()
	_add_factory()


## Thẻ một chặng, trả về cột để thêm nội dung.
func _stage_card(number: int, stage: int) -> VBoxContainer:
	var column := UIKit.vbox(UIKit.card(_list))
	var mark := tr("JOURNEY_DONE") if stage > number else (
			tr("JOURNEY_NOW") if stage == number else "")
	UIKit.label(column, "%d. %s %s" % [number, tr("STAGE_%d" % number), mark], 44)
	_text(column, tr("STAGE_%d_INFO" % number))
	return column


func _text(column: VBoxContainer, text: String, size: int = 30) -> Label:
	var label := UIKit.label(column, text, size)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


## Dòng điều kiện: xanh khi đã đạt.
func _need(column: VBoxContainer, met: bool, text: String) -> void:
	_text(column, ("✓ " if met else "• ") + text).add_theme_color_override("font_color",
			Color(0.1, 0.5, 0.15) if met else Color(0.65, 0.3, 0.05))


func _add_garage(stage: int) -> void:
	_stage_card(1, stage)
	var column := _stage_card(2, stage)
	if not Economy.has_garage():
		UIKit.button(column, tr("JOURNEY_OPEN_GARAGE") % MoneyFormat.short(Economy.garage_open_cost()),
				func() -> void: UIManager.open(SLOT_SCENE,
				func(popup: Control) -> void: popup.kind = "garage"), 90)


func _add_manager(stage: int) -> void:
	var data := GameState.data
	var column := _stage_card(3, stage)
	if data.manager:
		return
	var cfg: Dictionary = Economy.balance["manager"]
	var types := BusinessSystem.staff_types(data)
	_need(column, Economy.has_garage(), tr("NEED_GARAGE"))
	_need(column, data.level >= int(cfg["level"]), tr("NEED_LEVEL") % int(cfg["level"]))
	_need(column, types >= int(cfg["staff_types"]),
			tr("NEED_STAFF") % [int(cfg["staff_types"]), types])
	_text(column, tr("STAFF_SALARY") % MoneyFormat.short(int(cfg["salary"])))
	var button := UIKit.button(column, tr("JOURNEY_HIRE_MANAGER") % MoneyFormat.short(int(cfg["cost"])),
			func() -> void: _do(Economy.hire_manager()), 90)
	button.disabled = (not Economy.has_garage() or data.level < int(cfg["level"])
			or types < int(cfg["staff_types"]))


func _add_expansion() -> void:
	var data := GameState.data
	var column := _stage_card(4, BusinessSystem.stage(data))
	if not data.manager:
		_need(column, false, tr("NEED_MANAGER"))
	for entry: Dictionary in Economy.balance["branches"]:
		var id: String = entry["id"]
		var key := "BRANCH_" + id.to_upper()
		_text(column, "%s · %s" % [tr(key), tr(key + "_INFO")], 34)
		_text(column, tr("PER_HOUR") % MoneyFormat.short(int(entry["per_hour"])))
		var button := UIKit.button(column, tr("JOURNEY_OWNED") if id in data.branches
				else tr("JOURNEY_BUY") % MoneyFormat.short(int(entry["cost"])),
				func() -> void: _do(Economy.open_branch(id)), 90)
		button.disabled = not data.manager or id in data.branches
	_text(column, tr("DEALER_INFO"), 34)
	var dealer := UIKit.button(column, tr("JOURNEY_OWNED") if data.dealer
			else tr("JOURNEY_OPEN_DEALER") % MoneyFormat.short(int(Economy.balance["dealer"]["cost"])),
			func() -> void: _open_dealer(), 90)
	dealer.disabled = not data.manager or data.dealer


## Mở đại lý xong thì vào thẳng màn nhập hàng.
func _open_dealer() -> void:
	var result := Economy.open_dealer()
	_do(result)
	if result == BusinessSystem.Result.OK:
		UIManager.close_top()
		UIManager.open(BUSINESS_SCENE)


func _add_factory() -> void:
	var data := GameState.data
	var column := _stage_card(5, BusinessSystem.stage(data))
	var cfg: Dictionary = Economy.balance["factory"]
	if not data.factory:
		_need(column, data.dealer, tr("NEED_DEALER"))
		_need(column, data.branches.size() >= int(cfg["branches_needed"]),
				tr("NEED_BRANCHES") % [int(cfg["branches_needed"]), data.branches.size()])
		var build := UIKit.button(column,
				tr("JOURNEY_BUILD") % MoneyFormat.short(int(cfg["cost"])),
				func() -> void: _do(Economy.build_factory()), 90)
		build.disabled = not data.dealer or data.branches.size() < int(cfg["branches_needed"])
	else:
		_need(column, data.won, tr("JOURNEY_GOAL")
				% [mini(data.stat("own_sold"), int(cfg["goal"])), int(cfg["goal"])])


func _add_victory() -> void:
	var data := GameState.data
	var column := UIKit.vbox(UIKit.card(_list))
	UIKit.label(column, tr("VICTORY_TITLE"), 46, true).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text(column, tr("VICTORY_INFO") % [data.stat("sold"), data.stat("own_sold"),
			MoneyFormat.short(data.stat("profit"))], 34)


func _do(result: BusinessSystem.Result) -> void:
	match result:
		BusinessSystem.Result.OK:
			AudioManager.play("level")
			AudioManager.vibrate()
		BusinessSystem.Result.NO_MONEY:
			UIManager.toast(tr("MSG_NO_MONEY"))
