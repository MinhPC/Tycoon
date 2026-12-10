extends GamePopup
## Chợ xe: danh sách xe đang rao, đếm ngược đợt mới.

const CARD_SCENE := preload("res://scenes/components/car_card.tscn")

var _timer_label: Label
var _list: VBoxContainer


func _ready() -> void:
	add_title(tr("MARKET_TITLE"))
	_timer_label = Label.new()
	_timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_timer_label.add_theme_font_size_override("font_size", 32)
	body.add_child(_timer_label)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, get_viewport_rect().size.y * 0.58)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 20)
	scroll.add_child(_list)

	add_button(tr("MARKET_REFRESH"), _on_refresh_pressed)
	add_button(tr("COMMON_CLOSE"), UIManager.close_top)

	var timer := Timer.new()
	timer.autostart = true
	timer.timeout.connect(_tick)
	add_child(timer)

	EventBus.market_changed.connect(_rebuild)
	Economy.refresh_market_if_due()
	_rebuild()
	_tick()


func _tick() -> void:
	Economy.refresh_market_if_due()
	var left := maxi(0, GameState.data.market_refresh_unix - int(Time.get_unix_time_from_system()))
	@warning_ignore("integer_division")
	_timer_label.text = tr("MARKET_NEXT") % ("%02d:%02d" % [left / 60, left % 60])


func _rebuild() -> void:
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	for car: CarInstance in GameState.data.market:
		var card := CARD_SCENE.instantiate()
		card.setup(car)
		card.inspect_requested.connect(_on_inspect)
		card.buy_requested.connect(_on_buy)
		_list.add_child(card)
	if GameState.data.market.is_empty():
		var label := Label.new()
		label.text = tr("MARKET_EMPTY")
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_list.add_child(label)


func _on_inspect(uid: String) -> void:
	_report(Economy.inspect_car(uid))


func _on_buy(uid: String) -> void:
	var car := MarketSystem.find_listing(GameState.data, uid)
	var result := Economy.buy_car(uid)
	_report(result)
	if result == MarketSystem.Result.OK:
		AudioManager.play("buy")
		AudioManager.vibrate()
		var message := tr("MSG_BOUGHT" if Economy.has_garage() else "MSG_BOUGHT_STREET")
		if not car.hidden_defect.is_empty():
			message += "\n" + tr("CAR_DEFECT") % tr("DEFECT_" + car.hidden_defect.to_upper())
		UIManager.toast(message)


func _report(result: MarketSystem.Result) -> void:
	if result == MarketSystem.Result.NO_MONEY:
		UIManager.toast(tr("MSG_NO_MONEY"))
	elif result == MarketSystem.Result.NO_SLOT:
		UIManager.toast(tr("MSG_NO_SLOT" if Economy.has_garage() else "MSG_NO_SPOT"))


func _on_refresh_pressed() -> void:
	Economy.refresh_market()
