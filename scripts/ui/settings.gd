extends GamePopup
## Cài đặt: âm thanh, rung, xuất/nhập và xoá save.

var _delete_button: Button
var _confirm_delete := false
var _import_button: Button
var _confirm_import := false


func _ready() -> void:
	add_title(tr("SETTINGS_TITLE"))
	_add_toggle("SETTINGS_SOUND", GameState.data.sound_on, Economy.set_sound)
	_add_toggle("SETTINGS_VIBRATION", GameState.data.vibration_on, Economy.set_vibration)
	add_button(tr("SETTINGS_EXPORT"), _on_export)
	_import_button = add_button(tr("SETTINGS_IMPORT"), _on_import)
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


func _on_export() -> void:
	DisplayServer.clipboard_set(SaveManager.export_text())
	UIManager.toast(tr("SETTINGS_EXPORTED"))


## Bấm hai lần vì nhập sẽ ghi đè tiến trình hiện tại.
func _on_import() -> void:
	if not _confirm_import:
		_confirm_import = true
		_import_button.text = tr("SETTINGS_IMPORT_CONFIRM")
		return
	if SaveManager.import_text(DisplayServer.clipboard_get()):
		UIManager.close_top()
		UIManager.toast(tr("SETTINGS_IMPORTED"))
	else:
		UIManager.toast(tr("SETTINGS_IMPORT_BAD"))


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
