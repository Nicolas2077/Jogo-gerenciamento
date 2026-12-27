extends Camera2D

## Camera follow: smooth follow player with map bounds
## Does not affect gameplay logic

@export var map_size: Vector2i = Vector2i(3840, 3840)
@export var smoothing: float = 0.10
@export var follow_player: Node2D = null

var _current_target: Vector2 = Vector2.ZERO

func _ready() -> void:
	# Find player if not assigned
	if not follow_player:
		follow_player = get_tree().get_root().find_child("Player", true, false)

	if follow_player:
		_current_target = follow_player.global_position
		global_position = _current_target

func _process(delta: float) -> void:
	if not is_instance_valid(follow_player):
		return

	var target = follow_player.global_position
	# Antecipacao leve na direcao do movimento.
	if follow_player is CharacterBody2D:
		target += follow_player.velocity * 0.16

	# Smooth follow
	_current_target = _current_target.lerp(target, 1.0 - pow(1.0 - smoothing, delta * 60.0))
	global_position = _current_target

	# Clamp to map bounds (camera shows viewport, so offset by half viewport)
	var viewport = get_viewport_rect()
	var half_w = viewport.size.x / 2.0 / zoom.x
	var half_h = viewport.size.y / 2.0 / zoom.y

	global_position.x = clamp(global_position.x, half_w, map_size.x - half_w)
	global_position.y = clamp(global_position.y, half_h, map_size.y - half_h)