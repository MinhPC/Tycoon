extends GamePopup
## Đại lý xe mới và nhà máy: nhập hàng, thiết kế mẫu xe, theo dõi tồn kho.

var _list: VBoxContainer
## Bản thiết kế đang chọn.
var _spec := {"name": "VX-1", "body": "sedan", "engine": "petrol", "trim": "standard", "tier": "mid"}


func _ready() -> void:
	add_title(tr("BUSINESS_TITLE"))
	content.custom_minimum_size = Vector2(980, 0)
	_list = UIKit.scroll_list(body, get_viewport_rect().size.y, 0.62)
	add_button(tr("COMMON_CLOSE"), UIManager.close_top)
	EventBus.business_changed.connect(_rebuild, CONNECT_DEFERRED)
	_rebuild()


func _rebuild() -> void:
	# Đang gõ tên mẫu xe thì chưa dựng lại, kẻo mất bàn phím.
	var focused := get_viewport().gui_get_focus_owner()
	if focused is LineEdit and is_ancestor_of(focused):
		return
	UIKit.clear(_list)
	if GameState.data.factory:
		_add_factory()
	if GameState.data.dealer:
		_add_dealer()


func _add_factory() -> void:
	var data := GameState.data
	var cfg: Dictionary = Economy.balance["factory"]
	UIKit.label(_list, tr("FACTORY_HEADER"), 46, true)
	UIKit.label(_list, tr("FACTORY_TREND") % tr("BODY_" + BusinessSystem.trend(Economy.local_day(),
			Economy.balance).to_upper()), 32, true)
	for spec: Dictionary in data.designs:
		var title := "%s · %s %s %s" % [spec["name"], tr("BODY_" + spec["body"].to_upper()),
				tr("ENGINE_" + spec["engine"].to_upper()), tr("TRIM_" + spec["trim"].to_upper())]
		_add_line("own", spec["id"], title, "FACTORY_MAKE")
	if data.designs.size() < int(cfg["max_designs"]):
		_add_designer()


func _add_designer() -> void:
	var cfg: Dictionary = Economy.balance["factory"]
	var column := UIKit.vbox(UIKit.card(_list))
	UIKit.label(column, tr("DESIGN_TITLE"), 42)
	var edit := LineEdit.new()
	edit.text = _spec["name"]
	edit.max_length = 12
	edit.custom_minimum_size = Vector2(0, 90)
	var box := StyleBoxFlat.new()
	box.bg_color = Color.WHITE
	box.border_color = Color(0.8, 0.62, 0.35)
	box.set_border_width_all(4)
	box.set_corner_radius_all(20)
	box.content_margin_left = 24
	edit.add_theme_stylebox_override("normal", box)
	edit.add_theme_color_override("font_color", Color(0.25, 0.14, 0.08))
	edit.add_theme_color_override("caret_color", Color(0.25, 0.14, 0.08))
	edit.add_theme_font_size_override("font_size", 40)
	edit.text_changed.connect(func(value: String) -> void: _spec["name"] = value)
	edit.text_submitted.connect(func(_value: String) -> void: edit.release_focus())
	column.add_child(edit)
	_add_choice(column, "body", cfg["bodies"].keys())
	_add_choice(column, "engine", cfg["engines"].keys())
	_add_choice(column, "trim", cfg["trims"].keys())
	_add_choice(column, "tier", cfg["tiers"].keys())
	var cost := (int(cfg["bodies"][_spec["body"]]) + int(cfg["engines"][_spec["engine"]])
			+ int(cfg["trims"][_spec["trim"]]))
	var tier: Dictionary = cfg["tiers"][_spec["tier"]]
	UIKit.label(column, tr("LINE_PRICE") % [MoneyFormat.short(cost),
			MoneyFormat.short(roundi(cost * float(tier["markup"])))], 30)
	UIKit.button(column, tr("DESIGN_CREATE") % MoneyFormat.short(int(cfg["design_cost"])),
			_create, 90)


## Nút bấm để xoay vòng qua các lựa chọn.
func _add_choice(column: VBoxContainer, field: String, options: Array) -> void:
	var key := "%s_%s" % [field.to_upper(), String(_spec[field]).to_upper()]
	UIKit.button(column, "%s: %s" % [tr("FIELD_" + field.to_upper()), tr(key)], func() -> void:
		_spec[field] = options[(options.find(_spec[field]) + 1) % options.size()]
		get_viewport().gui_release_focus()
		_rebuild.call_deferred(), 80)


func _add_dealer() -> void:
	var data := GameState.data
	var cfg: Dictionary = Economy.balance["dealer"]
	UIKit.label(_list, tr("DEALER_HEADER") % [BusinessSystem.dealer_lines(data),
			int(cfg["max_lines"])], 46, true)
	for model: CarModel in Economy.models.values():
		if model.unlock_level <= data.level:
			_add_line("new", model.id, model.full_name(), "DEALER_ORDER")


func _add_line(kind: String, id: String, title: String, action: String) -> void:
	var data := GameState.data
	var cfg: Dictionary = Economy.balance["dealer" if kind == "new" else "factory"]
	var column := UIKit.vbox(UIKit.card(_list))
	UIKit.label(column, title, 38).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var cost := BusinessSystem.unit_cost(data, kind, id, Economy.balance, Economy.models)
	var price := BusinessSystem.unit_price(data, kind, id, Economy.balance, Economy.models)
	UIKit.label(column, tr("LINE_PRICE") % [MoneyFormat.short(cost), MoneyFormat.short(price)], 30)
	var entry := BusinessSystem.line(data, kind, id)
	UIKit.label(column, tr("LINE_STOCK") % [0 if entry.is_empty() else int(entry["count"]),
			MoneyFormat.duration(BusinessSystem.sale_seconds(data, kind, id, Economy.local_day(),
			Economy.balance, Economy.models))], 30)
	UIKit.button(column, tr(action) % [int(cfg["batch"]), MoneyFormat.short(cost * int(cfg["batch"]))],
			func() -> void: _do(Economy.restock(kind, id)), 90)


func _create() -> void:
	var spec := _spec.duplicate()
	spec["name"] = String(spec["name"]).strip_edges()
	if spec["name"].is_empty():
		spec["name"] = "VX-%d" % (GameState.data.designs.size() + 1)
	get_viewport().gui_release_focus()
	_spec["name"] = "VX-%d" % (GameState.data.designs.size() + 2)
	_do(Economy.add_design(spec))


func _do(result: BusinessSystem.Result) -> void:
	match result:
		BusinessSystem.Result.OK:
			AudioManager.play("buy")
			AudioManager.vibrate()
		BusinessSystem.Result.NO_MONEY:
			UIManager.toast(tr("MSG_NO_MONEY"))
		BusinessSystem.Result.FULL:
			UIManager.toast(tr("MSG_STOCK_FULL"))
