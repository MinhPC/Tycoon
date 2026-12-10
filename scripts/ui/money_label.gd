class_name MoneyLabel
extends Label
## Nhãn số tiền, đếm chạy tới giá trị mới.

var _shown: int = 0
var _tween: Tween


func set_value(value: int, animate: bool = true) -> void:
	if _tween:
		_tween.kill()
	if not animate:
		_show_value(value)
		return
	var from := _shown
	_tween = create_tween()
	_tween.tween_method(
			func(t: float) -> void: _show_value(from + roundi((value - from) * t)),
			0.0, 1.0, 0.4)


func _show_value(value: int) -> void:
	_shown = value
	text = MoneyFormat.short(value)
