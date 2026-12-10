extends Node
## Nạp save khi mở game, tự lưu định kỳ và khi app bị tạm dừng/thoát.

const DEFAULT_SAVE_PATH := "user://save.json"

## Đổi bằng `-- --save-path=...` khi chạy thử, để không đè save thật.
var save_path := DEFAULT_SAVE_PATH

## Tắt khi save thuộc phiên bản game mới hơn, tránh ghi đè mất dữ liệu.
var _can_save := true


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--save-path="):
			save_path = arg.trim_prefix("--save-path=")
	load_game()
	var timer := Timer.new()
	timer.wait_time = float(Economy.balance["autosave_seconds"])
	timer.autostart = true
	timer.timeout.connect(save_game)
	add_child(timer)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_game()
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		EventBus.app_resumed.emit()


func load_game() -> void:
	var result := SaveStore.read(save_path, SaveData.SCHEMA_VERSION)
	_can_save = result["status"] != SaveStore.Status.NEWER
	match result["status"]:
		SaveStore.Status.OK:
			GameState.replace(SaveData.from_dict(result["data"], Economy.balance))
			return
		SaveStore.Status.CORRUPT:
			push_warning("Save bị hỏng, giữ lại bản .corrupt và tạo game mới.")
			DirAccess.copy_absolute(save_path, save_path + ".corrupt")
		SaveStore.Status.NEWER:
			push_warning("Save thuộc phiên bản mới hơn, phiên này sẽ không ghi đè.")
	GameState.replace(SaveData.new_game(Economy.balance))


func save_game() -> void:
	if not _can_save:
		return
	GameState.data.last_exit_unix = int(Time.get_unix_time_from_system())
	var error := SaveStore.write(save_path, GameState.data.to_dict())
	if error != OK:
		push_error("Lưu game thất bại: %s" % error_string(error))


func delete_save() -> void:
	SaveStore.delete(save_path)
	_can_save = true
	GameState.replace(SaveData.new_game(Economy.balance))
	save_game()
