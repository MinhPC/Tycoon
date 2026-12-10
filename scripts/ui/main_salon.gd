extends Control
## Salon nhìn từ trên xuống, placeholder bằng khối màu.

const HUD_SCENE := preload("res://scenes/components/hud.tscn")

## [khoá dịch, vùng theo tỉ lệ màn hình, màu]
const AREAS: Array = [
	["AREA_OFFICE", Rect2(0.04, 0.11, 0.42, 0.14), Color(0.99, 0.80, 0.35)],
	["AREA_GARAGE", Rect2(0.50, 0.11, 0.46, 0.22), Color(0.98, 0.58, 0.25)],
	["AREA_SHOWROOM", Rect2(0.04, 0.36, 0.92, 0.28), Color(0.97, 0.92, 0.78)],
	["AREA_PARKING", Rect2(0.04, 0.66, 0.92, 0.13), Color(0.72, 0.74, 0.76)],
	["AREA_ROAD", Rect2(0.0, 0.81, 1.0, 0.07), Color(0.36, 0.37, 0.41)],
]


func _ready() -> void:
	var ground := ColorRect.new()
	ground.color = Color(0.48, 0.80, 0.36)
	ground.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(ground)

	for area: Array in AREAS:
		_add_area(tr(area[0]), area[1], area[2])

	_add_market_button()

	var hud: Control = HUD_SCENE.instantiate()
	add_child(hud)


func _add_area(title: String, rect: Rect2, color: Color) -> void:
	var block := ColorRect.new()
	block.color = color
	_place(block, rect)
	add_child(block)
	var label := Label.new()
	label.text = title
	label.theme_type_variation = &"HudLabel"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	block.add_child(label)


func _add_market_button() -> void:
	var button := Button.new()
	button.text = tr("MAIN_MARKET")
	_place(button, Rect2(0.2, 0.9, 0.6, 0.075))
	button.pressed.connect(func() -> void: UIManager.toast(tr("COMMON_SOON")))
	add_child(button)


## Đặt control theo tỉ lệ để co giãn với mọi màn hình (aspect expand).
func _place(control: Control, rect: Rect2) -> void:
	control.anchor_left = rect.position.x
	control.anchor_top = rect.position.y
	control.anchor_right = rect.end.x
	control.anchor_bottom = rect.end.y
