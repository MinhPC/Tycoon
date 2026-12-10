class_name UIKit
## Hàm dựng nhanh các control dùng lại trong popup và thẻ.


static func label(parent: Node, text: String, font_size: int = 36,
		centered: bool = false) -> Label:
	var node := Label.new()
	node.text = text
	node.add_theme_font_size_override("font_size", font_size)
	node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if centered:
		node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(node)
	return node


static func button(parent: Node, text: String, on_pressed: Callable,
		height: float = 100.0) -> Button:
	var node := Button.new()
	node.text = text
	node.custom_minimum_size = Vector2(0, height)
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# PASS để vuốt trên nút vẫn cuộn được danh sách.
	node.mouse_filter = Control.MOUSE_FILTER_PASS
	node.pressed.connect(on_pressed)
	parent.add_child(node)
	return node


static func hbox(parent: Node, separation: int = 20) -> HBoxContainer:
	var node := HBoxContainer.new()
	node.add_theme_constant_override("separation", separation)
	parent.add_child(node)
	return node


static func vbox(parent: Node, separation: int = 14) -> VBoxContainer:
	var node := VBoxContainer.new()
	node.add_theme_constant_override("separation", separation)
	parent.add_child(node)
	return node


static func card(parent: Node) -> PanelContainer:
	var node := PanelContainer.new()
	node.theme_type_variation = &"CarCard"
	node.mouse_filter = Control.MOUSE_FILTER_PASS
	parent.add_child(node)
	return node


## Danh sách cuộn dọc chiếm `height_ratio` chiều cao màn hình.
static func scroll_list(parent: Control, screen_height: float,
		height_ratio: float) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, screen_height * height_ratio)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(scroll)
	var list := vbox(scroll, 20)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return list


static func clear(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()


## Nút phập phồng để chỉ cho người chơi bước tiếp theo.
static func pulse(node: Control) -> void:
	var start := func() -> void:
		var tween := node.create_tween().set_loops()
		tween.tween_property(node, "self_modulate", Color(1.6, 1.6, 0.7), 0.45)
		tween.tween_property(node, "self_modulate", Color.WHITE, 0.45)
	if node.is_inside_tree():
		start.call()
	else:
		node.tree_entered.connect(start, CONNECT_ONE_SHOT)
