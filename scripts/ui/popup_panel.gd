class_name GamePopup
extends Control
## Khung popup chung: nền mờ, bảng ở giữa, tiêu đề và nút đóng.

## Bảng ở giữa, UIManager dùng để làm hiệu ứng phóng to.
var content: PanelContainer
## Nơi lớp con thêm nội dung.
var body: VBoxContainer


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	content = PanelContainer.new()
	content.custom_minimum_size = Vector2(860, 0)
	content.resized.connect(func() -> void: content.pivot_offset = content.size / 2.0)
	center.add_child(content)

	body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 30)
	content.add_child(body)


func add_title(text: String) -> void:
	var title := Label.new()
	title.text = text
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 60)
	body.add_child(title)


func add_button(text: String, on_pressed: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, 110)
	button.pressed.connect(on_pressed)
	body.add_child(button)
	return button
