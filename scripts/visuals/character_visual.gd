extends Node2D

## Character visual (Player or Worker): body, head, elliptical shadow, walking animation, facing direction
## Attached as child to CharacterBody2D. Pure visual component.

@export var body_color: Color = Color(0.2, 0.6, 1.0, 1.0)
@export var head_color: Color = Color(0.9, 0.75, 0.6, 1.0)
@export var is_worker: bool = false

var _parent_body: CharacterBody2D
var _anim_time: float = 0.0

func _ready() -> void:
	_parent_body = get_parent() as CharacterBody2D
	if is_worker:
		body_color = Color(1.0, 0.6, 0.2, 1.0) # Worker orange

func _process(delta: float) -> void:
	if not is_instance_valid(_parent_body):
		return

	# Check if moving for animation
	var vel = _parent_body.velocity
	if vel.length() > 5.0:
		_anim_time += delta * 12.0
	else:
		_anim_time = lerp(_anim_time, 0.0, delta * 10.0)

	queue_redraw()

func _draw() -> void:
	# Elliptical shadow on ground
	var shadow_color = Color(0, 0, 0, 0.3)
	draw_ellipse_custom(Vector2(0, 14), Vector2(12, 6), shadow_color)

	# Bobbing offset when walking
	var bob = sin(_anim_time) * 3.0 if _anim_time > 0.0 else 0.0

	# Body (rounded torso / rectangle with color)
	var body_rect = Rect2(-10, -14 + bob, 20, 24)
	draw_rect(body_rect, body_color, true)

	# Head (circle on top)
	var head_pos = Vector2(0, -18 + bob)
	draw_circle(head_pos, 8, head_color)

	# Facing direction indicator / eyes (small notch or line pointing forward)
	var facing = Vector2.RIGHT.rotated(_parent_body.rotation)
	draw_line(head_pos, head_pos + facing * 8, Color(0.1, 0.1, 0.1, 1.0), 2.0)

func draw_ellipse_custom(pos: Vector2, radius: Vector2, color: Color) -> void:
	var points = 16
	var pts = PackedVector2Array()
	for i in range(points):
		var angle = (float(i) / float(points)) * TAU
		pts.push_back(pos + Vector2(cos(angle) * radius.x, sin(angle) * radius.y))
	draw_polygon(pts, PackedColorArray([color]))
