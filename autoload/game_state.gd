extends Node
## Giữ dữ liệu đang chơi. Muốn thay đổi thì đi qua Economy hoặc system.

var data: SaveData = SaveData.new()


func replace(new_data: SaveData) -> void:
	data = new_data
	EventBus.state_loaded.emit()
