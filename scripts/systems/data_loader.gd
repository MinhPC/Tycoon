class_name DataLoader
## Đọc dữ liệu tĩnh dạng JSON trong res://data/.


static func load_json(path: String) -> Dictionary:
	var text := FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Dictionary:
		return parsed
	push_error("Không đọc được dữ liệu: %s" % path)
	return {}
