extends Node
## Nạp save khi mở game, tự lưu định kỳ và khi app bị tạm dừng/thoát.

const DEFAULT_SAVE_PATH := "user://save.json"

## Đổi bằng `-- --save-path=...` khi chạy thử, để không đè save thật.
var save_path := DEFAULT_SAVE_PATH
## Mốc rời game chờ tính thu nhập offline. Giữ riêng vì mỗi lần lưu đều ghi đè last_exit_unix.
var away_since: int = 0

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
		if what == NOTIFICATION_APPLICATION_PAUSED:
			away_since = GameState.data.last_exit_unix
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		EventBus.app_resumed.emit()


func load_game() -> void:
	var result := SaveStore.read(save_path, SaveData.SCHEMA_VERSION)
	_can_save = result["status"] != SaveStore.Status.NEWER
	match result["status"]:
		SaveStore.Status.OK:
			GameState.replace(SaveData.from_dict(result["data"], Economy.balance))
			away_since = GameState.data.last_exit_unix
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
	away_since = 0
	GameState.replace(SaveData.new_game(Economy.balance))
	save_game()


func export_text() -> String:
	return JSON.stringify(GameState.data.to_dict())


## Thay toàn bộ tiến trình bằng save dán vào. Trả về false nếu không hợp lệ.
func import_text(text: String) -> bool:
	var data := SaveData.parse_import(text, Economy.balance, Economy.models)
	if data == null:
		return false
	# Không tính thời gian vắng mặt cho save nhập vào.
	away_since = 0
	_can_save = true
	GameState.replace(data)
	save_game()
	return true
