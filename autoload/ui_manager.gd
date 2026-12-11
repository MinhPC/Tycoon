extends CanvasLayer
## Quản lý popup theo ngăn xếp, thông báo nổi và hiệu ứng nhấn nút.

var _stack: Array[Control] = []
var _toasts: Array[Control] = []


func _ready() -> void:
	layer = 10
	get_tree().node_added.connect(_on_node_added)
	get_tree().quit_on_go_back = false


func _notification(what: int) -> void:
	# Nút Back của Android: đóng popup trên cùng, hết popup thì thoát.
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if _stack.is_empty():
			SaveManager.save_game()
			get_tree().quit()
		else:
			close_top()


## Mở scene popup có script gốc là Popup (xem scripts/ui/popup_panel.gd).
## `setup` được gọi trước khi popup vào cây node, để truyền dữ liệu.
func open(scene: PackedScene, setup: Callable = Callable()) -> Control:
	var popup: Control = scene.instantiate()
	if setup.is_valid():
		setup.call(popup)
	add_child(popup)
	_stack.append(popup)
	popup.modulate.a = 0.0
	var tween := popup.create_tween()
	tween.tween_property(popup, "modulate:a", 1.0, 0.18)
	var content: Control = popup.get("content")
	content.scale = Vector2(0.8, 0.8)
	tween.parallel().tween_property(content, "scale", Vector2.ONE, 0.25) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return popup


func close_top() -> void:
	if _stack.is_empty():
		return
	var popup: Control = _stack.pop_back()
	var tween := popup.create_tween()
	tween.tween_property(popup, "modulate:a", 0.0, 0.12)
	tween.tween_callback(popup.queue_free)


func has_popup() -> bool:
	return not _stack.is_empty()


## Đóng hết popup để nhìn thấy salon.
func close_all() -> void:
	while not _stack.is_empty():
		close_top()


## Đóng một popup bất kỳ trong ngăn xếp.
func close(popup: Control) -> void:
	if popup in _stack:
		_stack.erase(popup)
		popup.queue_free()


## Dòng chữ nổi lên rồi mờ dần.
func toast(message: String) -> void:
	var panel := PanelContainer.new()
	panel.theme_type_variation = &"HudPill"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var label := Label.new()
	label.text = message
	label.theme_type_variation = &"HudLabel"
	label.add_theme_font_size_override("font_size", 34)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(900, 0)
	panel.add_child(label)
	add_child(panel)
	_toasts = _toasts.filter(func(item: Variant) -> bool: return is_instance_valid(item))
	var screen := get_viewport().get_visible_rect().size
	panel.reset_size()
	panel.position = Vector2((screen.x - panel.size.x) / 2.0,
			screen.y * 0.7 - _toasts.size() * 110.0)
	_toasts.append(panel)
	var tween := panel.create_tween()
	tween.tween_property(panel, "position:y", panel.position.y - 60.0, 2.0)
	tween.parallel().tween_property(panel, "modulate:a", 0.0, 0.4).set_delay(1.6)
	tween.tween_callback(panel.queue_free)


## Số tiền bay lên giữa màn hình.
func float_money(amount: int) -> void:
	var label := Label.new()
	label.text = "+" + MoneyFormat.short(amount)
	label.theme_type_variation = &"HudLabel"
	label.add_theme_font_size_override("font_size", 90)
	label.add_theme_color_override("font_color", Color(0.45, 1.0, 0.4))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	var screen := get_viewport().get_visible_rect().size
	label.size = Vector2(screen.x, 110)
	label.position = Vector2(0, screen.y * 0.45)
	var tween := label.create_tween()
	tween.tween_property(label, "position:y", screen.y * 0.12, 1.1) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.3).set_delay(0.8)
	tween.tween_callback(label.queue_free)


## Chùm hạt bung ra một lần (tiền, lấp lánh) tại `at`.
func burst(at: Vector2, color: Color, amount: int = 40) -> void:
	var particles := CPUParticles2D.new()
	particles.position = at
	particles.one_shot = true
	particles.explosiveness = 0.9
	particles.amount = amount
	particles.lifetime = 1.0
	particles.direction = Vector2.UP
	particles.spread = 80.0
	particles.initial_velocity_min = 400.0
	particles.initial_velocity_max = 900.0
	particles.gravity = Vector2(0, 1500)
	particles.scale_amount_min = 12.0
	particles.scale_amount_max = 22.0
	particles.angle_max = 90.0
	particles.color = color
	add_child(particles)
	particles.emitting = true
	particles.finished.connect(particles.queue_free)


func screen_point(x_ratio: float, y_ratio: float) -> Vector2:
	return get_viewport().get_visible_rect().size * Vector2(x_ratio, y_ratio)


func _on_node_added(node: Node) -> void:
	var button := node as BaseButton
	if button == null:
		return
	button.button_down.connect(_bounce.bind(button, Vector2(0.92, 0.92)))
	button.button_up.connect(_bounce.bind(button, Vector2.ONE))


func _bounce(button: BaseButton, target: Vector2) -> void:
	AudioManager.play("tick")
	button.pivot_offset = button.size / 2.0
	button.create_tween().tween_property(button, "scale", target, 0.1) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
