extends Area2D
class_name TapBall

signal popped(is_bonus: bool, world_pos: Vector2)

@export var radius: float = 32.0
var velocity: Vector2 = Vector2.ZERO
var color: Color = Color.WHITE
var is_bonus: bool = false
var popped_locked: bool = false

const BOUNCE_DAMP: float = 0.85
const FRICTION: float = 0.40

func _ready() -> void:
	add_to_group("balls")
	set_process_unhandled_input(true)
	queue_redraw()

func setup(p_radius: float, p_velocity: Vector2, p_color: Color, p_is_bonus: bool) -> void:
	radius = p_radius
	velocity = p_velocity
	color = p_color
	is_bonus = p_is_bonus

	var cs := $CollisionShape2D
	if cs and cs.shape is CircleShape2D:
		(cs.shape as CircleShape2D).radius = radius

	queue_redraw()

func _process(delta: float) -> void:
	position += velocity * delta

	var size := get_viewport_rect().size
	var min_x := radius
	var max_x := size.x - radius
	var min_y := radius
	var max_y := size.y - radius

	if position.x < min_x:
		position.x = min_x
		velocity.x = -velocity.x * BOUNCE_DAMP
	elif position.x > max_x:
		position.x = max_x
		velocity.x = -velocity.x * BOUNCE_DAMP

	if position.y < min_y:
		position.y = min_y
		velocity.y = -velocity.y * BOUNCE_DAMP
	elif position.y > max_y:
		position.y = max_y
		velocity.y = -velocity.y * BOUNCE_DAMP

	# лёгкое трение — плавнее движение, меньше “дёрга”
	velocity = velocity.lerp(Vector2.ZERO, FRICTION * delta)

func _unhandled_input(event: InputEvent) -> void:
	var pressed := false
	var p := Vector2.ZERO

	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		pressed = true
		p = event.position
	elif event is InputEventScreenTouch and event.pressed:
		pressed = true
		p = event.position

	if not pressed:
		return

	if global_position.distance_to(p) <= radius and not popped_locked:
		popped_locked = true
		emit_signal("popped", is_bonus, global_position)

		var tw := get_tree().create_tween()
		tw.tween_property(self, "scale", Vector2.ONE * 1.35, 0.07)
		tw.tween_property(self, "scale", Vector2.ONE * 0.0, 0.08)
		tw.tween_callback(queue_free)

func _draw() -> void:
	draw_circle(Vector2(3, 4), radius, Color(0, 0, 0, 0.22))
	draw_circle(Vector2.ZERO, radius, color)
	draw_circle(Vector2(-radius * 0.12, -radius * 0.12), radius * 0.78, color.lightened(0.18))
	draw_arc(Vector2.ZERO, radius - 1.0, 0.0, TAU, 60, Color(1, 1, 1, 0.55), 2.0)
	draw_circle(Vector2(-radius * 0.35, -radius * 0.35), radius * 0.18, Color(1, 1, 1, 0.85))

	if is_bonus:
		draw_circle(Vector2.ZERO, radius * 0.32, Color(1, 1, 1, 0.9))
