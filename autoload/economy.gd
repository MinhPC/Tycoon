extends Node
## Nơi duy nhất thay đổi tiền, kim cương, kinh nghiệm.

var balance: Dictionary = {}


func _ready() -> void:
	balance = DataLoader.load_json("res://data/balance.json")


func add_money(amount: int) -> void:
	assert(amount >= 0)
	GameState.data.money += amount
	EventBus.money_changed.emit(GameState.data.money)


func spend_money(amount: int) -> bool:
	assert(amount >= 0)
	if GameState.data.money < amount:
		return false
	GameState.data.money -= amount
	EventBus.money_changed.emit(GameState.data.money)
	return true


func add_gems(amount: int) -> void:
	assert(amount >= 0)
	GameState.data.gems += amount
	EventBus.gems_changed.emit(GameState.data.gems)


func spend_gems(amount: int) -> bool:
	assert(amount >= 0)
	if GameState.data.gems < amount:
		return false
	GameState.data.gems -= amount
	EventBus.gems_changed.emit(GameState.data.gems)
	return true


func add_xp(amount: int) -> void:
	assert(amount >= 0)
	var data := GameState.data
	var max_level := int(balance["level"]["max"])
	data.xp += amount
	while data.level < max_level and data.xp >= xp_to_next():
		data.xp -= xp_to_next()
		data.level += 1
		EventBus.level_up.emit(data.level)
	if data.level >= max_level:
		data.xp = 0
	EventBus.xp_changed.emit(data.level, data.xp, xp_to_next())


func xp_to_next() -> int:
	return EconomyMath.xp_to_next(GameState.data.level, balance)


func claim_free_money() -> void:
	add_money(int(balance["free_reward"]["money"]))


func claim_free_gems() -> void:
	add_gems(int(balance["free_reward"]["gems"]))


func set_sound(on: bool) -> void:
	GameState.data.sound_on = on


func set_vibration(on: bool) -> void:
	GameState.data.vibration_on = on
