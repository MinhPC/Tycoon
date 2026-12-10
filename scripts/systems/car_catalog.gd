class_name CarCatalog
## Nạp danh sách mẫu xe: id -> CarModel.


static func load_models(path: String = "res://data/cars.json") -> Dictionary:
	var raw := DataLoader.load_json(path)
	var colors: Array[Color] = []
	for hex: String in raw.get("colors", []):
		colors.append(Color(hex))
	var models := {}
	for entry: Dictionary in raw.get("models", []):
		var model := CarModel.new()
		model.id = entry["id"]
		model.display_name = entry["display_name"]
		model.brand = entry["brand"]
		model.tier = int(entry["tier"])
		model.base_price = int(entry["base_price"])
		model.unlock_level = int(entry["unlock_level"])
		model.body_type = str(entry.get("body", "sedan"))
		model.shape = entry.get("shape", {})
		model.sprite_path = str(entry.get("sprite_path", ""))
		model.colors = colors
		models[model.id] = model
	return models
