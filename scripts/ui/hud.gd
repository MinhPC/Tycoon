extends MarginContainer
## Thanh trên cùng: VIP → cấp → tiền → kim cương → cài đặt. Chỉ nghe EventBus.

const SHOP_SCENE := preload("res://scenes/shop.tscn")
const SETTINGS_SCENE := preload("res://scenes/settings.tscn")
const JOURNEY_SCENE := preload("res://scenes/journey.tscn")

var _badge: Button
var _level_label: Label
var _progress_label: Label
var _money_label: MoneyLabel
var _gems_label: Label


func _ready() -> void:
	_apply_margins()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	add_child(row)

	_add_badge(row)
	_add_level(row)
	_money_label = MoneyLabel.new()
	# Tiền không có nút "+": chỉ kiếm được từ kinh doanh.
	_add_currency(row, HudIcon.Kind.CASH, _money_label, 1.4)
	_gems_label = Label.new()
	_add_shop_button(_add_currency(row, HudIcon.Kind.GEM, _gems_label, 1.0))
	_add_settings(row)

	EventBus.money_changed.connect(func(value: int) -> void: _money_label.set_value(value))
	EventBus.gems_changed.connect(func(value: int) -> void: _gems_label.text = str(value))
	EventBus.xp_changed.connect(_on_xp_changed)
	EventBus.state_loaded.connect(_refresh)
	EventBus.business_changed.connect(_refresh_badge)
	EventBus.cars_changed.connect(_refresh_badge)
	_refresh()


func _refresh_badge() -> void:
	_badge.text = tr("STAGE_%d" % BusinessSystem.stage(GameState.data))


func _refresh() -> void:
	_refresh_badge()
	_money_label.set_value(GameState.data.money, false)
	_gems_label.text = str(GameState.data.gems)
	_on_xp_changed(GameState.data.level, GameState.data.xp, Economy.xp_to_next())


func _on_xp_changed(level: int, xp: int, xp_to_next: int) -> void:
	_level_label.text = str(level)
	@warning_ignore("integer_division")
	_progress_label.text = "%d%%" % (xp * 100 / maxi(1, xp_to_next))


## Chừa phần tai thỏ/camera đục lỗ trên điện thoại.
func _apply_margins() -> void:
	var top := 20
	if OS.has_feature("mobile"):
		var safe := DisplayServer.get_display_safe_area()
		var scale_y := get_viewport_rect().size.y / float(DisplayServer.window_get_size().y)
		top += roundi(safe.position.y * scale_y)
	add_theme_constant_override("margin_top", top)
	add_theme_constant_override("margin_left", 16)
	add_theme_constant_override("margin_right", 16)


func _pill(row: HBoxContainer) -> HBoxContainer:
	var panel := PanelContainer.new()
	panel.theme_type_variation = &"HudPill"
	row.add_child(panel)
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	return box


func _hud_label(label: Label) -> Label:
	label.theme_type_variation = &"HudLabel"
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return label


## Danh xưng hiện tại; bấm để xem lộ trình.
func _add_badge(row: HBoxContainer) -> void:
	_badge = Button.new()
	_badge.custom_minimum_size = Vector2(0, 96)
	_badge.add_theme_font_size_override("font_size", 28)
	_badge.pressed.connect(func() -> void: UIManager.open(JOURNEY_SCENE))
	row.add_child(_badge)


func _add_level(row: HBoxContainer) -> void:
	var box := _pill(row)
	box.add_child(HudIcon.create(HudIcon.Kind.STAR))
	_level_label = _hud_label(Label.new())
	box.add_child(_level_label)
	_progress_label = _hud_label(Label.new())
	_progress_label.add_theme_font_size_override("font_size", 28)
	box.add_child(_progress_label)


func _add_currency(row: HBoxContainer, kind: HudIcon.Kind, label: Label,
		stretch: float) -> HBoxContainer:
	var box := _pill(row)
	var panel: Control = box.get_parent()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_stretch_ratio = stretch
	box.add_child(HudIcon.create(kind))
	_hud_label(label)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(label)
	return box


func _add_shop_button(box: HBoxContainer) -> void:
	var plus := Button.new()
	plus.text = "+"
	plus.custom_minimum_size = Vector2(70, 70)
	plus.pressed.connect(func() -> void: UIManager.open(SHOP_SCENE))
	box.add_child(plus)


func _add_settings(row: HBoxContainer) -> void:
	var button := Button.new()
	button.custom_minimum_size = Vector2(96, 96)
	button.pressed.connect(func() -> void: UIManager.open(SETTINGS_SCENE))
	var icon := HudIcon.create(HudIcon.Kind.GEAR)
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT,
			Control.PRESET_MODE_MINSIZE, 18)
	icon.custom_minimum_size = Vector2.ZERO
	button.add_child(icon)
	row.add_child(button)
