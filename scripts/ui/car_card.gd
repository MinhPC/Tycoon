extends PanelContainer
## Một xe đang rao ở chợ.

signal inspect_requested(uid: String)
signal buy_requested(uid: String)

var car: CarInstance


## Gọi trước khi thêm vào cây node.
func setup(listing: CarInstance) -> void:
	car = listing


func _ready() -> void:
	theme_type_variation = &"CarCard"
	mouse_filter = Control.MOUSE_FILTER_PASS
	var model := Economy.model_of(car)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	add_child(column)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 24)
	column.add_child(top)
	top.add_child(CarSprite.for_car(car, model.colors[car.color_index], Vector2(100, 200)))

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(info)
	_add_label(info, model.full_name(), 44)
	_add_label(info, tr("CAR_INFO") % [car.year, MoneyFormat.grouped(car.km)], 32)
	_add_stars(info)
	_add_label(info, MoneyFormat.short(car.purchase_price), 52).add_theme_color_override(
			"font_color", Color(0.8, 0.25, 0.05))
	# Có mốc so sánh thì người chơi mới biết rẻ hay đắt; xe có lỗi ẩn đáng giá thấp hơn thế.
	if not car.inspected:
		_add_label(info, tr("CAR_LOOKS") % MoneyFormat.short(Economy.estimate_value(car)), 30)

	if car.inspected:
		_add_inspection(column)

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 20)
	column.add_child(buttons)
	if not car.inspected:
		_add_button(buttons, tr("CAR_INSPECT") % MoneyFormat.short(Economy.inspect_fee(car)),
				func() -> void: inspect_requested.emit(car.uid))
	_add_button(buttons, tr("CAR_BUY"), func() -> void: buy_requested.emit(car.uid))
	if GuideSystem.tutorial_step(GameState.data) == 1:
		UIKit.pulse(buttons.get_child(-1))


func _add_inspection(column: VBoxContainer) -> void:
	var parts := PackedStringArray()
	for part: String in Economy.balance["condition_weights"]:
		parts.append("%s %d%%" % [tr("PART_" + part.to_upper()), roundi(float(car.get(part)) * 100)])
	_add_label(column, " · ".join(parts), 30).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_add_label(column, tr("CAR_ESTIMATE") % MoneyFormat.short(Economy.estimate_value(car)), 32)
	if car.hidden_defect.is_empty():
		_add_label(column, tr("CAR_NO_DEFECT"), 32)
	else:
		_add_label(column, tr("CAR_DEFECT") % tr("DEFECT_" + car.hidden_defect.to_upper()), 32) \
				.add_theme_color_override("font_color", Color(0.8, 0.1, 0.1))


func _add_label(parent: Control, text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	parent.add_child(label)
	return label


func _add_stars(parent: Control) -> void:
	var row := HBoxContainer.new()
	var stars := clampi(roundi(EconomyMath.condition(car, Economy.balance) * 5.0), 1, 5)
	for i in 5:
		var star := HudIcon.create(HudIcon.Kind.STAR, 40.0)
		if i >= stars:
			star.modulate = Color(0.45, 0.45, 0.45, 0.35)
		row.add_child(star)
	parent.add_child(row)


func _add_button(parent: Control, text: String, on_pressed: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, 100)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# PASS để vuốt trên nút vẫn cuộn được danh sách.
	button.mouse_filter = Control.MOUSE_FILTER_PASS
	button.pressed.connect(on_pressed)
	parent.add_child(button)
