extends Node2D

var bubbles: Array = []
var seeded: bool = false

func _ready() -> void:
	_make_bubbles()
	queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_SIZE_CHANGED:
		_make_bubbles()
		queue_redraw()

func _make_bubbles() -> void:
	var s := get_viewport_rect().size
	seed(1337)
	bubbles.clear()
	for i in 24:
		var p := Vector2(randf_range(0, s.x), randf_range(0, s.y))
		var r := randf_range(18.0, 55.0)
		var col := Color.from_hsv(randf(), 0.25, 1.0, 0.10)
		bubbles.append([p, r, col])

func _draw() -> void:
	var s := get_viewport_rect().size
	var top := Color(0.18, 0.18, 0.22)
	var bot := Color(0.10, 0.10, 0.14)

	# градиент полосами
	for i in 40:
		var t: float = float(i) / 39.0
		var c := top.lerp(bot, t)
		draw_rect(Rect2(0, t * s.y, s.x, s.y / 40.0 + 1.0), c)

	# пузырьки (статичные)
	for b in bubbles:
		draw_circle(b[0], b[1], b[2])
