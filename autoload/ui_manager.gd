extends CanvasLayer
## Quản lý popup theo ngăn xếp, thông báo nổi và hiệu ứng nhấn nút.

var _stack: Array[Control] = []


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
func open(scene: PackedScene) -> Control:
	var popup: Control = scene.instantiate()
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


## Dòng chữ nổi lên rồi mờ dần.
func toast(message: String) -> void:
	var label := Label.new()
	label.text = message
	label.theme_type_variation = &"HudLabel"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	var screen := get_viewport().get_visible_rect().size
	label.size = Vector2(screen.x, 60)
	label.position = Vector2(0, screen.y * 0.7)
	var tween := label.create_tween()
	tween.tween_property(label, "position:y", screen.y * 0.62, 0.9)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.4).set_delay(0.5)
	tween.tween_callback(label.queue_free)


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
