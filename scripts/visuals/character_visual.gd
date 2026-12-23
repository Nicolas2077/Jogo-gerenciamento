extends Node2D

@export var body_color: Color = Color(0.2, 0.6, 1.0, 1.0)
@export var head_color: Color = Color(0.9, 0.75, 0.6, 1.0)

var _parent_body: CharacterBody2D
var _anim_time: float = 0.0
var _facing_right: bool = true

func _ready() -> void:
	_parent_body = get_parent() as CharacterBody2D

func _process(delta: float) -> void:
	if not is_instance_valid(_parent_body):
		return

	# Lock rotation to 0 so character never tilts upside down
	_parent_body.rotation = 0.0

	var vel = _parent_body.velocity
	if abs(vel.x) > 5.0:
		_facing_right = vel.x > 0.0

	if vel.length() > 5.0:
		_anim_time += delta * 12.0
	else:
		_anim_time = lerp(_anim_time, 0.0, delta * 10.0)

	queue_redraw()

func _draw() -> void:
	# Elliptical shadow on ground (never rotates or tilts)
	var shadow_color = Color(0, 0, 0, 0.3)
	draw_ellipse_custom(Vector2(0, 16), Vector2(14, 7), shadow_color)

	# Bobbing offset when walking
	var bob = sin(_anim_time) * 3.0 if _anim_time > 0.0 else 0.0

	# Direction multiplier for horizontal flip
	var dir_mult = 1.0 if _facing_right else -1.0

	# Body (rounded torso rectangle)
	var body_rect = Rect2(-10, -12 + bob, 20, 24)
	draw_rect(body_rect, body_color, true)

	# Head (circle on top)
	var head_pos = Vector2(0, -18 + bob)
	draw_circle(head_pos, 8, head_color)

	# Eye / facing indicator pointing towards facing direction
	var eye_pos = head_pos + Vector2(4 * dir_mult, -1)
	draw_circle(eye_pos, 2.5, Color(0.1, 0.1, 0.1, 1.0))

func draw_ellipse_custom(pos: Vector2, radius: Vector2, color: Color) -> void:
	var points = 16
	var pts = PackedVector2Array()
	for i in range(points):
		var angle = (float(i) / float(points)) * TAU
		pts.push_back(pos + Vector2(cos(angle) * radius.x, sin(angle) * radius.y))
	draw_polygon(pts, PackedColorArray([color]))
