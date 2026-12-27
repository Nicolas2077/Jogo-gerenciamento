extends Node2D

## Click marker visual: visual feedback when clicking on ground or resource
## Attached to Main or spawned dynamically

var _markers: Array[Dictionary] = []

func _ready() -> void:
	set_process(true)

func add_marker(pos: Vector2) -> void:
	_markers.append({
		"pos": pos,
		"radius": 5.0,
		"alpha": 1.0,
		"timer": 0.0,
		"duration": 0.4
	})
	queue_redraw()

func _process(delta: float) -> void:
	if _markers.is_empty():
		return

	for i in range(_markers.size() - 1, -1, -1):
		var m = _markers[i]
		m.timer += delta
		m.radius += delta * 40.0
		m.alpha = 1.0 - (m.timer / m.duration)
		if m.alpha <= 0.0:
			_markers.remove_at(i)

	queue_redraw()

func _draw() -> void:
	for m in _markers:
		draw_arc(m.pos, m.radius, 0, TAU, 16, Color(1, 1, 1, m.alpha), 2.5, true)
		draw_circle(m.pos, 3.0, Color(1, 1, 1, m.alpha * 0.5))
