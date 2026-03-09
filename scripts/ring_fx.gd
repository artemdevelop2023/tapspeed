extends Node2D

var life: float = 0.45
var radius: float = 10.0

var conf_pos: Array[Vector2] = []
var conf_vel: Array[Vector2] = []
var conf_col: Array[Color] = []

func _ready() -> void:
	for i in 18:
		conf_pos.append(Vector2.ZERO)
		var dir := Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0))
		if dir.length() < 0.01:
			dir = Vector2(0, -1)
		dir = dir.normalized()
		conf_vel.append(dir * randf_range(140.0, 320.0))
		conf_col.append(Color.from_hsv(randf(), 0.9, 1.0, 1.0))

func _process(delta: float) -> void:
	life -= delta
	radius += 260.0 * delta

	var a: float = clampf(life / 0.45, 0.0, 1.0)
	modulate.a = a

	for i in conf_pos.size():
		conf_vel[i].y += 520.0 * delta
		conf_vel[i] = conf_vel[i].lerp(Vector2.ZERO, 1.6 * delta)
		conf_pos[i] += conf_vel[i] * delta

	if life <= 0.0:
		queue_free()

	queue_redraw()

func _draw() -> void:
	var c := Color.from_hsv(randf(), 0.8, 1.0, 1.0)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 64, c, 6.0)

	var a: float = clampf(life / 0.45, 0.0, 1.0)
	for i in conf_pos.size():
		var col := conf_col[i]
		col.a = a
		draw_rect(Rect2(conf_pos[i], Vector2(6, 6)), col)
