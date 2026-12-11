extends PanelContainer
## Một xe trong gara: trước/sau, từng hạng mục và tiến trình sửa.

signal repair_requested(uid: String, part: String)
signal rush_requested(uid: String)
signal repair_all_requested(uid: String)
signal list_requested(uid: String)
signal detail_requested(uid: String)
signal wash_finished(uid: String)

var car: CarInstance
## Hạng mục vừa sửa xong, để chiếu cảnh ăn mừng.
var finished_part := ""

var _progress: ProgressBar
var _time_label: Label
var _rush_button: Button


## Gọi trước khi thêm vào cây node.
func setup(owned: CarInstance, just_finished: String = "") -> void:
	car = owned
	finished_part = just_finished


func _ready() -> void:
	theme_type_variation = &"CarCard"
	mouse_filter = Control.MOUSE_FILTER_PASS
	var model := Economy.model_of(car)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	add_child(column)

	_add_label(column, "%s · %d" % [model.full_name(), car.year], 44)
	if not car.repair_part.is_empty():
		column.add_child(RepairBay.create(car, car.repair_part, false))
	elif not finished_part.is_empty():
		column.add_child(RepairBay.create(car, finished_part, true))
	elif not car.wash_shown:
		var bay := RepairBay.create(car, RepairBay.WASH, false)
		bay.washed.connect(func() -> void: wash_finished.emit(car.uid))
		column.add_child(bay)
	else:
		_add_before_after(column, model)
	_add_label(column, tr("GARAGE_COST") % [
			MoneyFormat.short(car.purchase_price + car.repair_spent),
			MoneyFormat.short(car.purchase_price), MoneyFormat.short(car.repair_spent)], 30)
	_add_label(column, tr("GARAGE_VALUE") % MoneyFormat.short(Economy.estimate_value(car)), 36)
	# Đã lên sàn: thẻ chỉ còn lại để chiếu cảnh "đã xong".
	if car.state != CarInstance.State.IN_GARAGE:
		_add_label(column, tr("MSG_LISTED"), 36)
		return
	if car.repair_part.is_empty():
		_add_repair_all(column)
	for part: String in Economy.balance["condition_weights"]:
		_add_part_row(column, part)
	if not car.repair_part.is_empty():
		_rush_button = _make_button("", func() -> void: rush_requested.emit(car.uid))
		column.add_child(_rush_button)
		tick()
	if car.auto_list:
		_add_label(column, tr("GARAGE_WILL_LIST"), 30)
	var actions := UIKit.hbox(column)
	UIKit.button(actions, tr("CAR_DETAIL"), func() -> void: detail_requested.emit(car.uid), 90)
	var list_button := UIKit.button(actions, tr("CAR_LIST"),
			func() -> void: list_requested.emit(car.uid), 90)
	list_button.disabled = not car.repair_part.is_empty()
	if not list_button.disabled and GuideSystem.tutorial_step(GameState.data) == 3:
		UIKit.pulse(list_button)


## Cập nhật thanh tiến trình, không dựng lại thẻ để nút không bị mất khi đang bấm.
func tick() -> void:
	if car.repair_part.is_empty() or _progress == null:
		return
	var now := Time.get_unix_time_from_system()
	var total := float(maxi(1, car.repair_end_unix - car.repair_start_unix))
	_progress.value = clampf((now - car.repair_start_unix) / total, 0.0, 1.0)
	_time_label.text = MoneyFormat.duration(RepairSystem.seconds_left(car, int(now)))
	_rush_button.text = tr("GARAGE_RUSH") % Economy.repair_gem_cost(car)


func _add_repair_all(column: VBoxContainer) -> void:
	var total := Economy.repair_all_quote(car)
	if total["jobs"].is_empty():
		return
	var button := _make_button(tr("GARAGE_REPAIR_ALL") % [
			MoneyFormat.short(total["cost"]), MoneyFormat.duration(total["seconds"])],
			func() -> void: repair_all_requested.emit(car.uid))
	column.add_child(button)
	if GuideSystem.tutorial_step(GameState.data) == 2:
		UIKit.pulse(button)


func _add_before_after(column: VBoxContainer, model: CarModel) -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 60)
	column.add_child(row)
	var paint := model.colors[car.color_index]
	var before := _add_side(row, car.as_bought(), paint, tr("GARAGE_BEFORE"))
	before.dirt = 1.0
	before.polished = false
	_add_label(row, "→", 70).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_add_side(row, car, paint, tr("GARAGE_NOW"))


func _add_side(row: HBoxContainer, shown: CarInstance, paint: Color,
		title: String) -> CarSprite:
	var side := VBoxContainer.new()
	row.add_child(side)
	var sprite := CarSprite.for_car(shown, paint, Vector2(110, 220))
	sprite.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	side.add_child(sprite)
	var percent := roundi(EconomyMath.condition(shown, Economy.balance) * 100)
	_add_label(side, "%s %d%%" % [title, percent], 30).horizontal_alignment = \
			HORIZONTAL_ALIGNMENT_CENTER
	return sprite


func _add_part_row(column: VBoxContainer, part: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	column.add_child(row)

	var name_label := _add_label(row, tr("PART_" + part.to_upper()), 32)
	name_label.custom_minimum_size = Vector2(150, 0)

	var bar := ProgressBar.new()
	bar.max_value = 1.0
	bar.step = 0.001
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 30)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.value = float(car.get(part))
	row.add_child(bar)

	var slot_width := 300.0
	if car.repair_part == part:
		_progress = bar
		_time_label = _add_label(row, "", 36)
		_time_label.custom_minimum_size = Vector2(slot_width, 80)
		_time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	elif car.is_queued(part):
		var waiting := _add_label(row, tr("GARAGE_QUEUED"), 32)
		waiting.custom_minimum_size = Vector2(slot_width, 80)
		waiting.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	elif float(car.get(part)) >= RepairSystem.FULL:
		var done := _add_label(row, tr("GARAGE_DONE"), 32)
		done.custom_minimum_size = Vector2(slot_width, 80)
		done.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		done.add_theme_color_override("font_color", Color(0.15, 0.55, 0.2))
	else:
		var offer := Economy.repair_quote(car, part)
		var button := _make_button(tr("GARAGE_REPAIR") % [
				MoneyFormat.short(offer["cost"]), MoneyFormat.duration(offer["seconds"])],
				func() -> void: repair_requested.emit(car.uid, part))
		button.custom_minimum_size = Vector2(slot_width, 80)
		button.add_theme_font_size_override("font_size", 30)
		button.disabled = not car.repair_part.is_empty()
		row.add_child(button)


func _make_button(text: String, on_pressed: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, 90)
	# PASS để vuốt trên nút vẫn cuộn được danh sách.
	button.mouse_filter = Control.MOUSE_FILTER_PASS
	button.pressed.connect(on_pressed)
	return button


func _add_label(parent: Control, text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	parent.add_child(label)
	return label
