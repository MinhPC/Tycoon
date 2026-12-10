class_name CarModel
extends Resource
## Mẫu xe (dữ liệu tĩnh), nạp từ data/cars.json.

var id: String
var display_name: String
var brand: String
var tier: int
var base_price: int
var unlock_level: int
## "hatch" | "sedan" | "suv" | "pickup", quyết định hình vẽ.
var body_type: String
var sprite_path: String
var colors: Array[Color] = []


func full_name() -> String:
	return "%s %s" % [brand, display_name]
