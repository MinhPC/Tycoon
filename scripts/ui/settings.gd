extends GamePopup
## Cài đặt: âm thanh, rung, xoá save (xuất/nhập save làm sau).

var _delete_button: Button
var _confirm_delete := false


func _ready() -> void:
	add_title(tr("SETTINGS_TITLE"))
	_add_toggle("SETTINGS_SOUND", GameState.data.sound_on, Economy.set_sound)
	_add_toggle("SETTINGS_VIBRATION", GameState.data.vibration_on, Economy.set_vibration)
	_delete_button = add_button(tr("SETTINGS_DELETE"), _on_delete_pressed)
	add_button(tr("COMMON_CLOSE"), _close)


func _add_toggle(key: String, value: bool, setter: Callable) -> void:
	var button := add_button("", func() -> void: pass)
	button.toggle_mode = true
	button.button_pressed = value
	var update := func(on: bool) -> void:
		button.text = "%s: %s" % [tr(key), tr("COMMON_ON") if on else tr("COMMON_OFF")]
	update.call(value)
	button.toggled.connect(func(on: bool) -> void:
		setter.call(on)
		update.call(on))


## Bấm hai lần mới xoá để tránh lỡ tay.
func _on_delete_pressed() -> void:
	if not _confirm_delete:
		_confirm_delete = true
		_delete_button.text = tr("SETTINGS_DELETE_CONFIRM")
		return
	SaveManager.delete_save()
	UIManager.close_top()
	UIManager.toast(tr("SETTINGS_DELETED"))


func _close() -> void:
	SaveManager.save_game()
	UIManager.close_top()
