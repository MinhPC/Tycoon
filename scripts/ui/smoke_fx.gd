class_name Smoke
## Khói bốc lên từ xe đang sửa.


static func create(at: Vector2) -> CPUParticles2D:
	var particles := CPUParticles2D.new()
	particles.position = at
	particles.amount = 14
	particles.lifetime = 1.2
	particles.direction = Vector2.UP
	particles.spread = 35.0
	particles.initial_velocity_min = 40.0
	particles.initial_velocity_max = 90.0
	particles.gravity = Vector2(0, -60)
	particles.scale_amount_min = 10.0
	particles.scale_amount_max = 24.0
	particles.color = Color(0.55, 0.55, 0.58, 0.55)
	return particles
