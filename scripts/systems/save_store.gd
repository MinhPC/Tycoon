class_name SaveStore
## Đọc/ghi file save an toàn: ghi file tạm rồi đổi tên, giữ một bản dự phòng.

enum Status { OK, MISSING, CORRUPT, NEWER }


static func write(path: String, data: Dictionary) -> Error:
	var tmp_path := path + ".tmp"
	var file := FileAccess.open(tmp_path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(data))
	var write_error := file.get_error()
	file.close()
	if write_error != OK:
		return write_error
	# Chỉ sao lưu khi bản hiện tại còn đọc được, tránh đè bản dự phòng tốt.
	if not _parse(path).is_empty():
		DirAccess.copy_absolute(path, path + ".bak")
	return DirAccess.rename_absolute(tmp_path, path)


## Trả về {"status": Status, "data": Dictionary}.
static func read(path: String, current_version: int) -> Dictionary:
	var found_file := false
	for candidate: String in [path, path + ".tmp", path + ".bak"]:
		if not FileAccess.file_exists(candidate):
			continue
		found_file = true
		var data := _parse(candidate)
		if data.is_empty():
			continue
		if int(data.get("schema_version", 0)) > current_version:
			return {"status": Status.NEWER, "data": {}}
		return {"status": Status.OK, "data": data}
	return {"status": Status.CORRUPT if found_file else Status.MISSING, "data": {}}


static func delete(path: String) -> void:
	for candidate: String in [path, path + ".tmp", path + ".bak"]:
		if FileAccess.file_exists(candidate):
			DirAccess.remove_absolute(candidate)


static func _parse(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		return {}
	return json.data
