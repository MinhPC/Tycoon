extends Node
## Âm thanh và rung. Âm thanh làm ở giai đoạn 2.


func play(_sound_id: String) -> void:
	pass


func vibrate(duration_ms: int = 30) -> void:
	if GameState.data.vibration_on:
		Input.vibrate_handheld(duration_ms)
