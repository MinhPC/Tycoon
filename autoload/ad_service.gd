extends Node
## Giao diện quảng cáo có thưởng. Bản đầu thưởng ngay, không hiện quảng cáo.


func show_rewarded(on_reward: Callable) -> void:
	on_reward.call()
